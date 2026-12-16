class_name CardElementEffects
extends RefCounted
## Wendet die Element-Karten (`CardElementRules`, PRD Karten, Builds und Entwicklungen 8.1) an;
## `DungeonHitApplier` ruft sie beim Auflegen eines Zustands und nach jedem gelandeten Treffer.
## - Langer Brand, Flugfeuer und Starkstrom verändern den Zustand, bevor er aufliegt (Flugfeuer
##   nutzt das Überspringen des Brands beim Tod, wie Lauffeuer).
## - Stromfluss gibt einen frischen Schock abgeschwächt an die nächsten Gegner weiter; von dort
##   springt er nicht weiter.
## - Aschenexplosion und Kurzschluss treffen beim Tod; ihre Treffer lösen keine weitere Explosion
##   und keinen weiteren Kurzschluss aus (`AbilityHit.is_card_reaction`), so gibt es keine Kette.
## - Wandelkarte (PRD 8.3): Treffer des Start-Zaubers zählen anteilig gegen die Resistenz des
##   zweiten Elements und legen dessen Zustand schwächer dazu.
## - Plasma (PRD 8.2): Wer einen brennenden Geschockten berührt, fängt seinen Brand (wie Lauffeuer;
##   der gefangene Brand springt nur weiter, wenn auch dieser Gegner geschockt ist).
## - Splittertod und Thermoschock merken sich für das Bild je Auslösung einen `CardReactionBurst`;
##   die Welt holt sie mit `take_bursts` ab.

## Höchstens so viele Reaktionen warten aufs Abholen; ältere fallen weg. Schützt den Speicher, wenn
## niemand abholt (Balancing-Simulation ohne Bild). Kein Spielwert.
const MAX_PENDING_BURSTS: int = 64

var _rules: CardElementRules = CardElementRules.new()
var _horde: EnemyHorde
## Die Quelle der Treffer des Start-Zaubers (`AbilityHit.source_ability_id`), für die Wandelkarte.
var _start_source: StringName = &""
var _plasma_wait_ms: float = 0.0
var _bursts: Array[CardReactionBurst] = []


static func create(horde: EnemyHorde) -> CardElementEffects:
	var effects := CardElementEffects.new()
	effects._horde = horde
	return effects


## Ab jetzt gelten diese Regeln (aus allen gewählten Karten des Laufs); `start_source` ist die
## Quelle der Treffer des Start-Zaubers.
func configure(rules: CardElementRules, start_source: StringName = &"") -> void:
	_rules = rules
	_start_source = start_source


## Der Faktor der Resistenzen `resistances` auf den Treffer: mit Wandelkarte gemischt aus beiden
## Elementen (60 % erstes, 40 % zweites), sonst nur das Element des Treffers.
func get_element_factor(hit: AbilityHit, resistances: ElementResistances) -> float:
	var own := ElementResistances.get_factor_of(resistances, hit.element)
	if not _is_shifted(hit):
		return own
	var second := ElementResistances.get_factor_of(resistances, _rules.shift_to_element)
	return lerpf(own, second, _rules.shift_share)


## Der zweite Zustand eines Treffers des Start-Zaubers mit Wandelkarte (schwächer), sonst `null`.
func get_second_status(
	hit: AbilityHit, config: StatusEffectConfig, status_power: float
) -> StatusParams:
	if not _is_shifted(hit) or hit.is_burn:
		return null
	var power := (1.0 + status_power) * hit.status_power_factor * _rules.shift_status_share - 1.0
	return StatusParams.for_element(config, _rules.shift_to_element, power, hit.talents)


## Die seit dem letzten Abholen ausgelösten Reaktionen (Splittertod, Thermoschock), in der
## Reihenfolge der Auslösung; danach ist die Liste leer.
func take_bursts() -> Array[CardReactionBurst]:
	var taken := _bursts
	_bursts = []
	return taken


func _is_shifted(hit: AbilityHit) -> bool:
	return (
		_rules.shift_to_element != Element.Kind.NONE
		and hit.element == _rules.shift_from_element
		and not _start_source.is_empty()
		and hit.source_ability_id == _start_source
	)


## Ein Bild: Plasma prüft alle `plasma_check_ms`, wer einen brennenden Geschockten berührt, und
## zündet ihn an.
func advance(delta_ms: float) -> void:
	if _rules.plasma_radius_px <= 0.0:
		return
	_plasma_wait_ms -= delta_ms
	if _plasma_wait_ms > 0.0:
		return
	_plasma_wait_ms = _rules.plasma_check_ms
	var enemies := _horde.get_enemies()
	for carrier in enemies:
		var burn := carrier.conditions.burn
		if carrier.is_dying() or not burn.is_burning() or not carrier.conditions.shock.is_shocked():
			continue
		for other in _find_near(carrier, _rules.plasma_radius_px, enemies.size()):
			if not other.conditions.burn.is_burning():
				other.conditions.burn.catch_from(burn, 1.0, carrier.position)


## Verändert den Zustand, den ein Treffer gleich auflegt.
func boost_status(status: StatusParams) -> void:
	status.extend_duration(1.0 + _rules.status_duration_percent / 100.0)
	if status.element == Element.Kind.FIRE:
		status.duration_ms += _rules.burn_extra_ms
		status.damage_per_s_percent *= 1.0 + _rules.burn_power_percent / 100.0
		if _rules.flying_fire_targets > status.spread_count:
			status.spread_count = _rules.flying_fire_targets
			status.spread_radius_px = maxf(status.spread_radius_px, _rules.flying_fire_radius_px)
	elif status.element == Element.Kind.LIGHTNING:
		status.shock_crit_damage_bonus_percent *= 1.0 + _rules.shock_power_percent / 100.0
	elif status.element == Element.Kind.FROST:
		status.chill_buildup_factor *= 1.0 + _rules.chill_power_percent / 100.0
		status.freeze_bonus_ms += _rules.freeze_extra_ms
		status.is_permafrost = status.is_permafrost or _rules.permafrost


## Stromfluss: Hat `status` den Gegner `enemy` geschockt, bekommen die nächsten Gegner im Umkreis
## einen schwächeren Schock.
func spread_shock(enemy: DungeonEnemy, status: StatusParams) -> void:
	if _rules.current_flow_targets <= 0 or status.element != Element.Kind.LIGHTNING:
		return
	var weaker := StatusParams.create_shock(
		status.rules, status.shock_crit_damage_bonus_percent * _rules.current_flow_share
	)
	weaker.duration_factor = status.duration_factor
	for other in _find_near(enemy, _rules.current_flow_radius_px, _rules.current_flow_targets):
		other.conditions.shock.apply(weaker)


## Nach dem Schaden `amount` des Treffers `hit` an `enemy`: Aschenexplosion, wenn er am Brand
## gestorben ist, Kurzschluss, wenn er geschockt gestorben ist, Splittertod, wenn er eingefroren war
## (`was_frozen`: vor dem Treffer, denn Zersplittern beendet das Einfrieren). Gibt die neuen Treffer
## zurück.
func on_landed(
	hit: AbilityHit, enemy: DungeonEnemy, amount: float, was_frozen: bool = false
) -> Array[AbilityHit]:
	var extra_hits: Array[AbilityHit] = []
	if hit.is_card_reaction:
		return extra_hits
	if was_frozen and _rules.thermal_shock_percent > 0.0 and _is_fire_strike(hit):
		extra_hits.append_array(_thermal_shock(enemy, amount, hit))
	if not enemy.is_dying():
		return extra_hits
	if hit.is_burn and _rules.ash_radius_px > 0.0:
		extra_hits.append_array(_explode(enemy))
	if _rules.short_circuit_targets > 0 and enemy.conditions.shock.is_shocked():
		extra_hits.append_array(_short_circuit(enemy, amount, hit))
	var is_frozen := was_frozen or enemy.conditions.chill.is_frozen()
	if _rules.shatter_death_targets > 0 and is_frozen:
		extra_hits.append_array(_shatter_death(enemy, amount, hit))
	return extra_hits


func _explode(dead: DungeonEnemy) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var burn := dead.conditions.burn
	var damage := burn.damage_per_tick * _rules.ash_percent / 100.0 * _rules.ash_tick_count
	if damage <= 0.0:
		return hits
	for target_id in Targeting.find_enemies_in_radius(
		dead.position, _horde.get_targets(), _rules.ash_radius_px
	):
		if target_id == str(dead.id):
			continue
		var hit := AbilityHit.create(target_id, damage)
		hit.element = Element.Kind.FIRE
		hit.is_card_reaction = true
		hit.source_ability_id = burn.source_ability_id
		hit.meter_source = burn.meter_source
		hits.append(hit)
	return hits


func _short_circuit(dead: DungeonEnemy, amount: float, killing: AbilityHit) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var damage := amount * _rules.short_circuit_percent / 100.0
	for other in _find_near(dead, _rules.short_circuit_radius_px, _rules.short_circuit_targets):
		var hit := AbilityHit.create(str(other.id), damage)
		hit.element = Element.Kind.LIGHTNING
		hit.is_card_reaction = true
		hit.source_ability_id = killing.source_ability_id
		hit.meter_source = killing.meter_source
		hit.lifesteal_coefficient = killing.lifesteal_coefficient
		hits.append(hit)
	return hits


## Thermoschock: ein Feuertreffer, kein Takt; mit Wandelkarte zum Feuer zählt jeder Treffer des
## Start-Zaubers mit (Tauwetter), sonst wäre die Reaktion im Frost-Lauf tot.
func _is_fire_strike(hit: AbilityHit) -> bool:
	if hit.is_burn:
		return false
	if hit.element == Element.Kind.FIRE:
		return true
	return _rules.shift_to_element == Element.Kind.FIRE and _is_shifted(hit)


## Thermoschock: Das Einfrieren endet, und die Fläche um den Getroffenen (ihn eingeschlossen) nimmt
## `thermal_shock_percent` des Treffers als Feuer. Diese Treffer lösen keine Reaktion mehr aus.
func _thermal_shock(struck: DungeonEnemy, amount: float, hit: AbilityHit) -> Array[AbilityHit]:
	struck.conditions.chill.shatter()
	var hits: Array[AbilityHit] = []
	var damage := amount * _rules.thermal_shock_percent / 100.0
	var area: Array[DungeonEnemy] = [struck]
	area.append_array(
		_find_near(struck, _rules.thermal_shock_radius_px, _horde.get_enemies().size())
	)
	_note_burst(CardReactionBurst.Kind.THERMAL_SHOCK, struck, _rules.thermal_shock_radius_px, area)
	for target in area:
		var blast := AbilityHit.create(str(target.id), damage)
		blast.element = Element.Kind.FIRE
		blast.is_card_reaction = true
		blast.source_ability_id = hit.source_ability_id
		blast.meter_source = hit.meter_source
		blast.lifesteal_coefficient = hit.lifesteal_coefficient
		hits.append(blast)
	return hits


func _shatter_death(dead: DungeonEnemy, amount: float, killing: AbilityHit) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var damage := amount * _rules.shatter_death_percent / 100.0
	var near := _find_near(dead, _rules.shatter_death_radius_px, _rules.shatter_death_targets)
	_note_burst(CardReactionBurst.Kind.SHATTER_DEATH, dead, _rules.shatter_death_radius_px, near)
	for other in near:
		var hit := AbilityHit.create(str(other.id), damage)
		hit.element = Element.Kind.FROST
		hit.is_card_reaction = true
		hit.source_ability_id = killing.source_ability_id
		hit.meter_source = killing.meter_source
		hit.lifesteal_coefficient = killing.lifesteal_coefficient
		hits.append(hit)
	return hits


func _note_burst(
	kind: CardReactionBurst.Kind,
	origin: DungeonEnemy,
	radius_px: float,
	targets: Array[DungeonEnemy]
) -> void:
	var positions := PackedVector2Array()
	for target in targets:
		positions.append(target.position)
	if _bursts.size() >= MAX_PENDING_BURSTS:
		_bursts.pop_front()
	_bursts.append(CardReactionBurst.create(kind, origin.position, radius_px, positions))


## Die höchstens `count` nächsten lebenden Gegner um `enemy` im Umkreis `radius_px`.
func _find_near(enemy: DungeonEnemy, radius_px: float, count: int) -> Array[DungeonEnemy]:
	var near: Array[DungeonEnemy] = []
	for other in _horde.get_enemies():
		if other == enemy or other.is_dying():
			continue
		if other.position.distance_to(enemy.position) - other.get_hitbox_radius() <= radius_px:
			near.append(other)
	near.sort_custom(
		func(first: DungeonEnemy, second: DungeonEnemy) -> bool:
			return (
				first.position.distance_squared_to(enemy.position)
				< second.position.distance_squared_to(enemy.position)
			)
	)
	return near.slice(0, count)
