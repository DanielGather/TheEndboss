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

var _rules: CardElementRules = CardElementRules.new()
var _horde: EnemyHorde


static func create(horde: EnemyHorde) -> CardElementEffects:
	var effects := CardElementEffects.new()
	effects._horde = horde
	return effects


## Ab jetzt gelten diese Regeln (aus allen gewählten Karten des Laufs).
func configure(rules: CardElementRules) -> void:
	_rules = rules


## Verändert den Zustand, den ein Treffer gleich auflegt.
func boost_status(status: StatusParams) -> void:
	if status.element == Element.Kind.FIRE:
		status.duration_ms += _rules.burn_extra_ms
		if _rules.flying_fire_targets > status.spread_count:
			status.spread_count = _rules.flying_fire_targets
			status.spread_radius_px = maxf(status.spread_radius_px, _rules.flying_fire_radius_px)
	elif status.element == Element.Kind.LIGHTNING:
		status.shock_crit_damage_bonus_percent *= 1.0 + _rules.shock_power_percent / 100.0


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
## gestorben ist, Kurzschluss, wenn er geschockt gestorben ist. Gibt die neuen Treffer zurück.
func on_landed(hit: AbilityHit, enemy: DungeonEnemy, amount: float) -> Array[AbilityHit]:
	var extra_hits: Array[AbilityHit] = []
	if not enemy.is_dying() or hit.is_card_reaction:
		return extra_hits
	if hit.is_burn and _rules.ash_radius_px > 0.0:
		extra_hits.append_array(_explode(enemy))
	if _rules.short_circuit_targets > 0 and enemy.conditions.shock.is_shocked():
		extra_hits.append_array(_short_circuit(enemy, amount, hit))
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
