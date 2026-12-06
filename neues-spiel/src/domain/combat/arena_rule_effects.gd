class_name ArenaRuleEffects
extends RefCounted
## Was die Regeln der Figur (`CharacterRules`, PRD Berufungen und Passivbaum 4.2–4.4) im Boss-Kampf
## an den Treffern ändern, für `BossArenaConditions`: Schaden je Treffer nach Leben und Ziel und die
## drei Kernregeln mit eigener Wirkung. Die Arena kennt die Ziele nur als Kreise eines Bildes und
## das volle Leben nur vom Boss; deshalb: - Sturmfront springt zwischen den Zielen des letzten
## Bildes (mit dem Boss allein springt nichts). - Feuertod: Ein brennendes Ziel außer dem Boss, das
## verschwindet (zerstört oder abgezogen), explodiert mit dem ganzen Rest seines Brands und setzt
## Ziele im Umkreis in Brand. - Donnerschlag zählt jeden Treffer (Zauber und Kunstwerke) und schlägt
## im Umkreis des Ziels ein. Explosionen und Blitzschläge kommen beim nächsten Bild als Takte zurück
## (`take_ticks`): Sie laufen durch Abwehr, Faktor des Ziels und Lebensraub wie Brand-Takte, legen
## ihren Zustand aber hier auf. Meisterschaften (PRD 5.4): mehr Schaden unter Bedingungen (volles
## Leben, Ziele um die Figur, Krit gegen Ziele mit Zustand, zwei Zustände) und mehr Zustandsstärke
## (Krit, Boss). Frostweber (PRD Zauber, Auslöser, Runenwörter 4.8): mehr Schaden gegen spröde
## Ziele, Scherbenregen (endet „spröde“ eines Bosses, nimmt er ein Vielfaches seines letzten
## Treffers als Takt), Eispanzer (wird ein Boss spröde, füllt das Barriere) und weniger Schaden,
## solange ein Boss Frost auf der Leiste hat oder spröde ist (`get_player_damage_factor`). Zustand
## eines Kampfs.

var _conditions: BossConditions
var _vitals: PlayerVitals = null
var _rules: CharacterRules = CharacterRules.create_empty()
var _thunder: ThunderStrikeCounter = ThunderStrikeCounter.create(null)
## Gleichklang: die Zeichen der Ziele (Schlüsselknoten).
var _resonance: ElementResonance = ElementResonance.create(null)
## Die Kreise der Ziele im letzten Bild (Nummer → Kreis) und welche davon Bosse sind.
var _hitboxes: Dictionary[int, CircleHitbox] = {}
var _boss_ids: Array[int] = []
## Fällige Takte aus Explosionen und Blitzschlägen (Ziel, Schaden, Lebensraub).
var _ticks: Array[BossConditions.BurnTick] = []
## Wo seit dem letzten Abholen etwas einschlug: Blitzschläge (Mitte) und Explosionen (von → zu).
var _strike_centers: Array[Vector2] = []
var _blast_lines: Array[PackedVector2Array] = []
## Ziele um die Figur im letzten Bild (Meisterschaft).
var _nearby_count: int = 0
## Frostweber: der letzte Treffer je Ziel (vor seinen Faktoren) und je Boss, wie oft er schon spröde
## wurde (x) und wie oft „spröde“ schon endete (y), beim letzten Bild.
var _last_hit_damage: Dictionary[int, float] = {}
var _brittle_seen: Dictionary[int, Vector2i] = {}


static func create(conditions: BossConditions) -> ArenaRuleEffects:
	var effects := ArenaRuleEffects.new()
	effects._conditions = conditions
	return effects


## Ab jetzt gelten das Leben und die Regeln dieser Figur (`PlayerVitals.get_rules`).
func attach_player(vitals: PlayerVitals) -> void:
	_vitals = vitals
	_rules = vitals.get_rules()
	_conditions.use_rules(_rules)
	_thunder = ThunderStrikeCounter.create(_rules.get_thunder_strike())
	_resonance = ElementResonance.create(_rules.get_element_resonance())


## Faktor auf einen Treffer mit `element` am Ziel zur Kampfzeit `now_ms`: Brandbeschleuniger,
## Wundfieber, Schmerzrausch, Großwild (der Boss), Schwarmbrecher (Diener, Anker, Käfig), Am
## Abgrund, Reine Lehre, Frostweber (spröde), Herdenführer (`is_companion_hit`: ein Treffer eines
## Begleiters); dazu Gleichklang (liest das Zeichen des Ziels und zeichnet es neu) und die
## Meisterschaften (`is_crit`: ein kritischer Treffer).
func get_damage_factor(
	target_id: int,
	element: Element.Kind = Element.Kind.NONE,
	now_ms: float = 0.0,
	is_crit: bool = false,
	is_companion_hit: bool = false
) -> float:
	var target := _conditions.get_target(target_id)
	var is_burning := target != null and target.burn.is_burning()
	var is_brittle := target != null and target.frost.is_brittle()
	var life_fraction := _vitals.get_hp_fraction() if _vitals != null else 1.0
	var kind := TargetKindDamageRule.TargetKind.NORMAL
	if _boss_ids.has(target_id):
		kind = TargetKindDamageRule.TargetKind.BOSS
	var specialization := _rules.get_specialization().hit.get_factor(
		_vitals == null or _vitals.is_life_full(), _nearby_count, is_crit, _count_conditions(target)
	)
	return (
		_rules.get_hit_damage_factor(life_fraction, is_burning, kind, is_brittle, is_companion_hit)
		* _resonance.take_factor(str(target_id), element, now_ms)
		* specialization
	)


## Mehr Zustandsstärke für den Zustand eines Treffers am Ziel (Meisterschaften: Krit, Boss).
func get_extra_status_power(target_id: int, is_crit: bool) -> float:
	return _rules.get_specialization().conditions.get_extra_status_power(
		is_crit, _boss_ids.has(target_id)
	)


## Wo die Figur steht (nach `note_targets`): zählt die Ziele in ihrer Nähe, wenn eine
## Meisterschaft sie braucht.
func note_player_position(player_position: Vector2) -> void:
	var rule := _rules.get_specialization().hit
	_nearby_count = 0
	if not rule.counts_nearby_enemies():
		return
	for target_id in _hitboxes:
		var hitbox := _hitboxes[target_id]
		if player_position.distance_to(hitbox.center) - hitbox.radius <= rule.nearby_radius_px:
			_nearby_count += 1


## Nach einem Treffer am Ziel mit dem Schaden `hit_damage` (vor Schock, Spröde und dem Faktor des
## Ziels), der die Zustände `elements` aufgelegt hat: Sturmfront schockt die Nachbarn, Donnerschlag
## zählt den Treffer und merkt sich den fälligen Blitzschlag (im Damage-Meter ein Teil der Zeile von
## `hit_meter_source`, der Quelle des Treffers).
func on_hit(
	target_id: int,
	hit_damage: float,
	elements: Array[Element.Kind],
	status_power: float,
	now_ms: float,
	hit_meter_source: DamageMeterSource = null
) -> void:
	_last_hit_damage[target_id] = hit_damage
	if elements.has(Element.Kind.LIGHTNING):
		_spread_shock(target_id, hit_damage, status_power)
	if not _thunder.count_hit(now_ms) or not _hitboxes.has(target_id):
		return
	var rule := _rules.get_thunder_strike()
	var center := _hitboxes[target_id].center
	_strike_centers.append(center)
	for struck_id in _find_near(center, rule.radius_px, -1):
		_conditions.apply(struck_id, Element.Kind.LIGHTNING, status_power, hit_damage, 0.0)
		_add_tick(
			struck_id,
			hit_damage * rule.damage_percent / 100.0,
			1.0,
			DamageMeterSource.part_of(hit_meter_source, DamageMeterSource.PART_THUNDER_STRIKE)
		)


## Die Ziele dieses Bildes: Wer seit dem letzten brennend verschwunden ist (nicht der Boss),
## explodiert mit Feuertod. Danach merkt sie sich die Kreise und prüft die Bosse auf Spröde
## (Frostweber).
func note_targets(targets: Array[CombatTarget], status_power: float) -> void:
	var now: Dictionary[int, CircleHitbox] = {}
	for target in targets:
		now[target.target_id] = target.hitbox
		if target.kind == CombatTarget.Kind.BOSS and not _boss_ids.has(target.target_id):
			_boss_ids.append(target.target_id)
	var rule := _rules.get_death_explosion()
	if rule != null:
		for target_id in _hitboxes:
			if not now.has(target_id) and not _boss_ids.has(target_id):
				_explode(target_id, now, rule, status_power)
	_hitboxes = now
	_note_brittle()


## Faktor auf den Schaden an der Figur: weniger, solange ein Boss Frost auf der Leiste hat oder
## spröde ist (Frostweber, wie „unterkühlt“ im Dungeon); sonst 1.
func get_player_damage_factor() -> float:
	var factor := _rules.get_frost().chilled_enemy_damage_factor
	for boss_id in _boss_ids:
		var boss := _conditions.get_target(boss_id)
		if boss != null and (boss.frost.frost > 0.0 or boss.frost.is_brittle()):
			return factor
	return 1.0


## Die fälligen Takte aus Explosionen und Blitzschlägen (danach leer).
func take_ticks() -> Array[BossConditions.BurnTick]:
	var due := _ticks
	_ticks = []
	return due


## Die Mitten der Blitzschläge seit dem letzten Abholen (danach leer).
func take_strike_centers() -> Array[Vector2]:
	var centers := _strike_centers
	_strike_centers = []
	return centers


## Die Linien der Explosionen (vom Toten zum Getroffenen) seit dem letzten Abholen (danach leer).
func take_blast_lines() -> Array[PackedVector2Array]:
	var lines := _blast_lines
	_blast_lines = []
	return lines


func _explode(
	dead_id: int,
	now: Dictionary[int, CircleHitbox],
	rule: BurningDeathExplosionRule,
	status_power: float
) -> void:
	var dead := _conditions.get_target(dead_id)
	if dead == null or not dead.burn.is_burning():
		return
	var damage := dead.burn.get_remaining_damage()
	var center := _hitboxes[dead_id].center
	var fire_death := DamageMeterSource.create(
		DamageMeterSource.OWNER_FIRE_DEATH, DamageMeterSource.PART_DIRECT
	)
	for target_id in now:
		var hitbox := now[target_id]
		if center.distance_to(hitbox.center) > rule.radius_px + hitbox.radius:
			continue
		_blast_lines.append(PackedVector2Array([center, hitbox.center]))
		_conditions.apply(
			target_id, Element.Kind.FIRE, status_power, damage, 0.0, 1.0, 1.0, 0.0, fire_death
		)
		_add_tick(target_id, damage, rule.lifesteal_coefficient, fire_death)


## Sturmfront im Boss-Kampf: die nächsten Ziele um das geschockte (aus dem letzten Bild).
func _spread_shock(target_id: int, hit_damage: float, status_power: float) -> void:
	var rule := _rules.get_shock_spread()
	if rule == null or not _hitboxes.has(target_id):
		return
	var near := _find_near(_hitboxes[target_id].center, rule.radius_px, target_id)
	for other_id: int in near.slice(0, rule.target_count):
		_conditions.apply(other_id, Element.Kind.LIGHTNING, status_power, hit_damage, 0.0)


## Die Ziele, deren Kreis den Umkreis berührt, die nächsten zuerst (ohne `except_id`).
func _find_near(center: Vector2, radius_px: float, except_id: int) -> Array[int]:
	var near: Array[int] = []
	for target_id in _hitboxes:
		var hitbox := _hitboxes[target_id]
		if (
			target_id != except_id
			and center.distance_to(hitbox.center) <= radius_px + hitbox.radius
		):
			near.append(target_id)
	near.sort_custom(
		func(first: int, second: int) -> bool:
			return (
				center.distance_squared_to(_hitboxes[first].center)
				< center.distance_squared_to(_hitboxes[second].center)
			)
	)
	return near


## Eispanzer und Scherbenregen: Ist ein Boss seit dem letzten Bild spröde geworden, füllt das die
## Barriere; hat „spröde“ geendet, nimmt er ein Vielfaches seines letzten Treffers als Takt.
func _note_brittle() -> void:
	var frost := _rules.get_frost()
	if frost.shatter_rain == null and frost.freeze_barrier == null:
		return
	for boss_id in _boss_ids:
		var boss := _conditions.get_target(boss_id)
		if boss == null:
			continue
		var gauge := boss.frost
		var seen: Vector2i = _brittle_seen.get(boss_id, Vector2i.ZERO)
		_brittle_seen[boss_id] = Vector2i(gauge.brittle_count, gauge.brittle_end_count)
		if gauge.brittle_count > seen.x and frost.freeze_barrier != null and _vitals != null:
			_vitals.restore_barrier(
				_vitals.max_barrier * frost.freeze_barrier.brittle_barrier_percent / 100.0
			)
		if gauge.brittle_end_count > seen.y and frost.shatter_rain != null:
			var rain := frost.shatter_rain
			_add_tick(
				boss_id,
				_last_hit_damage.get(boss_id, 0.0) * rain.boss_hit_percent / 100.0,
				rain.lifesteal_coefficient,
				DamageMeterSource.create(
					DamageMeterSource.OWNER_SHATTER_RAIN, DamageMeterSource.PART_DIRECT
				)
			)


## Wie viele verschiedene Zustände das Ziel hat (Brand, Frost oder spröde, Schock).
static func _count_conditions(target: BossConditions.TargetConditions) -> int:
	if target == null:
		return 0
	var count := 1 if target.burn.is_burning() else 0
	count += 1 if target.frost.frost > 0.0 or target.frost.is_brittle() else 0
	count += 1 if target.shock.is_shocked() else 0
	return count


func _add_tick(
	target_id: int, damage: float, lifesteal_coefficient: float, meter_source: DamageMeterSource
) -> void:
	var tick := BossConditions.BurnTick.new()
	tick.target_id = target_id
	tick.damage = damage * _conditions.get_hit_factor(target_id, false)
	tick.lifesteal_coefficient = lifesteal_coefficient
	tick.meter_source = meter_source
	_ticks.append(tick)
