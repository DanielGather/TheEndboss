class_name DungeonRuleEffects
extends RefCounted
## Was die Regeln der Figur (`CharacterRules`, PRD Berufungen und Passivbaum 4.2–4.4) im Dungeon an
## den Treffern ändern, aus `DungeonHitApplier` herausgelöst: Schaden je Treffer nach Leben und
## Ziel, Lebensraub nach Leben, die verstärkten Zustände und die drei Kernregeln mit eigener Wirkung
## – Feuertod (brennende Tote explodieren), Sturmfront (Schock springt über) und Donnerschlag (jeder
## n-te Treffer ruft einen Blitzschlag). Gleichklang (Schlüsselknoten) zeichnet die Gegner mit dem
## Element ihres letzten Treffers. Ohne Figur (Simulation) gelten leere Regeln und volles Leben.
## Meisterschaften (PRD 5.4): mehr Schaden unter Bedingungen (volles Leben, Gegner um die Figur,
## Krit gegen Ziele mit Zustand, zwei Zustände) und mehr Zustandsstärke (Krit, Elite).
## Frostweber (PRD Zauber, Auslöser, Runenwörter 4.8): mehr Schaden gegen eingefrorene Gegner,
## Scherbenregen (stirbt ein eingefrorener Gegner; das Auftauen meldet `EnemyHorde`), Eispanzer
## (jedes Einfrieren füllt Barriere) und weniger Schaden von unterkühlten Gegnern (`EnemyHorde`).
## Zustand eines Laufs.

var _horde: EnemyHorde
var _vitals: PlayerVitals = null
var _rules: CharacterRules = CharacterRules.create_empty()
var _thunder: ThunderStrikeCounter = ThunderStrikeCounter.create(null)
var _resonance: ElementResonance = ElementResonance.create(null)
var _ice_armor: IceArmor = IceArmor.create(null)
## Lebende Gegner um die Figur bei der letzten Anwendung der Treffer (Meisterschaft).
var _nearby_count: int = 0


static func create(horde: EnemyHorde) -> DungeonRuleEffects:
	var effects := DungeonRuleEffects.new()
	effects._horde = horde
	return effects


## Ab jetzt gelten das Leben und die Regeln dieser Figur (`PlayerVitals.get_rules`).
func attach_player(vitals: PlayerVitals) -> void:
	_vitals = vitals
	_rules = vitals.get_rules()
	_thunder = ThunderStrikeCounter.create(_rules.get_thunder_strike())
	_resonance = ElementResonance.create(_rules.get_element_resonance())
	var frost := _rules.get_frost()
	_ice_armor = IceArmor.create(frost.freeze_barrier)
	_horde.shatter_rain = frost.shatter_rain
	_horde.chilled_damage_factor = frost.chilled_enemy_damage_factor


## Wo die Figur steht, bevor Treffer angewandt werden: zählt die Gegner in ihrer Nähe, wenn eine
## Meisterschaft sie braucht.
func note_player_position(player_position: Vector2) -> void:
	var rule := _rules.get_specialization().hit
	_nearby_count = 0
	if not rule.counts_nearby_enemies():
		return
	for enemy in _horde.get_enemies():
		var gap := enemy.position.distance_to(player_position) - enemy.get_hitbox_radius()
		if not enemy.is_dying() and gap <= rule.nearby_radius_px:
			_nearby_count += 1


## Faktor auf einen Treffer am Gegner zur Laufzeit `now_ms` (Takte: 1): Brandbeschleuniger,
## Wundfieber, Schmerzrausch, Großwild (Elite), Schwarmbrecher (alle anderen), Am Abgrund, Reine
## Lehre, Frostweber (eingefroren), Herdenführer (Treffer der Glutgeister sind Begleiter); dazu
## Gleichklang (liest das Zeichen des Gegners und zeichnet ihn neu).
func get_damage_factor(hit: AbilityHit, enemy: DungeonEnemy, now_ms: float = 0.0) -> float:
	if hit.is_burn:
		return 1.0
	var kind := TargetKindDamageRule.TargetKind.NORMAL
	if enemy.elite != null:
		kind = TargetKindDamageRule.TargetKind.ELITE
	var specialization := _rules.get_specialization().hit.get_factor(
		_vitals == null or _vitals.is_life_full(),
		_nearby_count,
		hit.is_crit,
		_count_conditions(enemy)
	)
	return (
		_rules.get_hit_damage_factor(
			_get_life_fraction(),
			enemy.conditions.burn.is_burning(),
			kind,
			enemy.conditions.chill.is_frozen(),
			hit.source_ability_id == AbilityHit.SOURCE_EMBER_SPIRITS
		)
		* _resonance.take_factor(str(enemy.id), hit.element, now_ms)
		* specialization
	)


## Mehr Zustandsstärke für den Zustand dieses Treffers (Meisterschaften: Krit, Elite).
func get_extra_status_power(hit: AbilityHit, enemy: DungeonEnemy) -> float:
	return _rules.get_specialization().conditions.get_extra_status_power(
		hit.is_crit, enemy.elite != null
	)


## Faktor auf den Lebensraub (Zähne zeigen).
func get_lifesteal_factor() -> float:
	return _rules.get_lifesteal_factor(_get_life_fraction())


## Verstärkt den Zustand, den ein Treffer gleich auflegt (`CharacterRules.boost_status`).
func boost_status(status: StatusParams) -> void:
	_rules.boost_status(status)


## Sturmfront: Hat ein Treffer `enemy` mit `status` geschockt, bekommen die nächsten Gegner im
## Umkreis denselben Schock; von dort springt er nicht weiter.
func spread_shock(enemy: DungeonEnemy, status: StatusParams) -> void:
	var rule := _rules.get_shock_spread()
	if rule == null or status.element != Element.Kind.LIGHTNING:
		return
	var near: Array[DungeonEnemy] = []
	for other in _horde.get_enemies():
		if other == enemy or other.is_dying():
			continue
		if other.position.distance_to(enemy.position) - other.get_hitbox_radius() <= rule.radius_px:
			near.append(other)
	near.sort_custom(
		func(first: DungeonEnemy, second: DungeonEnemy) -> bool:
			return (
				first.position.distance_squared_to(enemy.position)
				< second.position.distance_squared_to(enemy.position)
			)
	)
	for other: DungeonEnemy in near.slice(0, rule.target_count):
		other.conditions.shock.apply(status)


## Nach dem Schaden eines gelandeten Treffers `hit` an `enemy` (zur Laufzeit `now_ms`): Feuertod,
## wenn er dabei brennend gestorben ist, Scherbenregen, wenn er eingefroren (`was_frozen`: vor dem
## Treffer) gestorben ist, Eispanzer, wenn ihn dieser Treffer eingefroren hat, und Donnerschlag,
## wenn dieser Treffer der n-te war. Gibt die neuen Treffer zurück (der Aufrufer wendet sie wie alle
## an).
func on_landed(
	hit: AbilityHit, enemy: DungeonEnemy, now_ms: float, was_frozen: bool = false
) -> Array[AbilityHit]:
	var extra_hits: Array[AbilityHit] = []
	var is_frozen := enemy.conditions.chill.is_frozen()
	if is_frozen and not was_frozen:
		_ice_armor.on_frozen(_vitals, now_ms)
	if enemy.is_dying():
		extra_hits.append_array(_explode(enemy))
		if was_frozen or is_frozen:
			extra_hits.append_array(
				ShatterRain.hits_around(
					enemy, _horde.get_targets(), _rules.get_frost().shatter_rain
				)
			)
	if not hit.is_burn and not hit.is_thunder_strike and _thunder.count_hit(now_ms):
		extra_hits.append_array(_strike(hit, enemy))
	return extra_hits


## Feuertod: Der brennend Gestorbene explodiert; jeder Getroffene bekommt einen Feuer-Treffer (der
## ihn in Brand setzt) und zeigt eine Flammenzunge vom Toten her.
func _explode(dead: DungeonEnemy) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var rule := _rules.get_death_explosion()
	var burn := dead.conditions.burn
	if rule == null or not burn.is_burning():
		return hits
	var damage := dead.get_def().hp * rule.max_hp_percent / 100.0
	for target_id in Targeting.find_enemies_in_radius(
		dead.position, _horde.get_targets(), rule.radius_px
	):
		var hit := AbilityHit.create(target_id, damage)
		hit.element = Element.Kind.FIRE
		hit.source_ability_id = burn.source_ability_id
		hit.meter_source = DamageMeterSource.create(
			DamageMeterSource.OWNER_FIRE_DEATH, DamageMeterSource.PART_DIRECT
		)
		hit.lifesteal_coefficient = rule.lifesteal_coefficient
		hits.append(hit)
		var neighbor := _horde.get_enemy(int(target_id))
		if neighbor != null:
			neighbor.conditions.burn.mark_caught(dead.position)
	return hits


## Donnerschlag: Blitzschaden im Umkreis des Ziels, ein Anteil des Treffers; die Ansicht zeigt am
## Ziel den Blitzeinschlag (wie beim Krit auf einen geschockten Gegner).
func _strike(hit: AbilityHit, enemy: DungeonEnemy) -> Array[AbilityHit]:
	var rule := _rules.get_thunder_strike()
	enemy.conditions.shock.crits_taken += 1
	var hits: Array[AbilityHit] = []
	for target_id in Targeting.find_enemies_in_radius(
		enemy.position, _horde.get_targets(), rule.radius_px
	):
		var strike := AbilityHit.create(target_id, hit.amount * rule.damage_percent / 100.0)
		strike.element = Element.Kind.LIGHTNING
		strike.is_thunder_strike = true
		strike.source_ability_id = hit.source_ability_id
		strike.meter_source = DamageMeterSource.part_of(
			hit.meter_source, DamageMeterSource.PART_THUNDER_STRIKE
		)
		strike.lifesteal_coefficient = hit.lifesteal_coefficient
		hits.append(strike)
	return hits


## Wie viele verschiedene Zustände der Gegner hat (Brand, Kälte oder Eis, Schock).
static func _count_conditions(enemy: DungeonEnemy) -> int:
	var conditions := enemy.conditions
	var count := 1 if conditions.burn.is_burning() else 0
	count += 1 if conditions.chill.is_chilled() or conditions.chill.is_frozen() else 0
	count += 1 if conditions.shock.is_shocked() else 0
	return count


func _get_life_fraction() -> float:
	return _vitals.get_hp_fraction() if _vitals != null else 1.0
