extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 7.1 und 17.12): Funkenseelen. Funken fliegen auf den nächsten
# Gegner, treffen jeden einmal, durchschlagen je nach Stufe weitere, vergehen an der Reichweite,
# entstehen nicht ohne Ziel und überschreiten `max_active_sparks` nie.

const TOLERANCE: float = 0.001

var _field: SparkField
var _params: SparkSoulsParams
var _rng: RandomNumberGenerator


func before_each() -> void:
	_field = SparkField.new()
	_params = SparkSoulsParams.new()
	_rng = RandomNumberGenerator.new()
	_rng.seed = 1


func _enemy(enemy_id: String, x: float, y: float = 0.0, radius: float = 20.0) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, Vector2(x, y), radius)


func _stats(damage: float = 10.0, crit_chance: float = 0.0) -> FireballCombatStats:
	return FireballCombatStats.create(damage, crit_chance, 2.0, 0.0)


func _spawn(count: int, pierce: int, enemies: Array[TargetCandidate], damage: float = 10.0) -> void:
	_field.spawn(Vector2.ZERO, count, pierce, _params, enemies, _stats(damage), _rng)


func _fly(seconds: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for step in roundi(seconds * 1000.0 / 16.0):
		hits.append_array(_field.advance(16.0, enemies, _params))
	return hits


func test_no_target_in_range_means_no_spark() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("far", _params.range_px + 50.0)]

	_spawn(2, 0, enemies)

	assert_eq(_field.get_sparks().size(), 0)


func test_a_spark_flies_to_the_nearest_enemy_and_hits_it_once() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("far", 300.0), _enemy("near", 150.0)]
	_spawn(1, 0, enemies)

	var hits := _fly(1.0, enemies)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "near")
	assert_almost_eq(hits[0].amount, 10.0, TOLERANCE)
	assert_eq(_field.get_sparks().size(), 0, "ohne Durchschlag vergeht der Funke am Treffer")


func test_two_sparks_go_for_the_two_nearest_enemies() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", 150.0), _enemy("b", 200.0, 150.0)]
	_spawn(2, 0, enemies)

	var hits := _fly(1.0, enemies)

	var hit_ids: Array[String] = []
	for hit in hits:
		hit_ids.append(hit.target_id)
	hit_ids.sort()
	assert_eq(hit_ids, ["a", "b"] as Array[String])


func test_two_sparks_with_one_enemy_both_fly_at_it() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("only", 150.0)]
	_spawn(2, 0, enemies)

	var hits := _fly(1.0, enemies)

	assert_eq(hits.size(), 2)


func test_pierce_lets_a_spark_hit_the_next_enemy_behind_but_each_one_only_once() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("first", 100.0), _enemy("second", 200.0)]
	_spawn(1, 1, enemies)

	var hits := _fly(1.0, enemies)

	assert_eq(hits.size(), 2)
	assert_eq(hits[0].target_id, "first")
	assert_eq(hits[1].target_id, "second")
	assert_eq(_field.get_sparks().size(), 0)


func test_without_pierce_the_enemy_behind_is_not_hit() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("first", 100.0), _enemy("second", 200.0)]
	_spawn(1, 0, enemies)

	var hits := _fly(1.0, enemies)

	assert_eq(hits.size(), 1)


func test_a_spark_vanishes_at_the_end_of_its_range() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("edge", _params.range_px - 10.0, 0.0, 1.0)]
	_spawn(1, 0, enemies)
	enemies.clear()

	_fly(2.0, enemies)

	assert_eq(_field.get_sparks().size(), 0)


func test_the_number_of_flying_sparks_never_exceeds_the_maximum() -> void:
	_params.max_active_sparks = 5
	var enemies: Array[TargetCandidate] = [_enemy("target", 400.0)]

	for orb in 10:
		_spawn(3, 0, enemies)

	assert_eq(_field.get_sparks().size(), 5)


func test_the_damage_comes_from_the_given_stats_and_crits_count() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("target", 150.0)]
	_field.spawn(Vector2.ZERO, 1, 0, _params, enemies, _stats(10.0, 1.0), _rng)

	var hits := _fly(1.0, enemies)

	assert_almost_eq(hits[0].amount, 20.0, TOLERANCE, "100 % Krit mit Faktor 2")
	assert_true(hits[0].is_crit)


func test_the_trail_keeps_only_the_configured_number_of_positions() -> void:
	_params.trail_length = 3
	var enemies: Array[TargetCandidate] = [_enemy("target", 400.0)]
	_spawn(1, 0, enemies)

	for step in 10:
		_field.advance(16.0, enemies, _params)

	assert_eq(_field.get_sparks()[0].trail.size(), 3)


func test_the_default_params_and_effects_are_valid() -> void:
	var effect := SparkSoulsEffect.new()
	effect.params = _params

	assert_eq(_params.validate(), [] as Array[String])
	assert_eq(effect.validate(), [] as Array[String])
	effect.params = null
	assert_string_contains(" ".join(effect.validate()), "params fehlt")
	effect.sparks_per_orb = 0
	assert_string_contains(" ".join(effect.validate()), "sparks_per_orb")


func test_the_effects_of_the_stages_replace_each_other_in_the_tally() -> void:
	var first := SparkSoulsEffect.new()
	first.params = _params
	var second := SparkSoulsEffect.new()
	second.params = _params
	second.sparks_per_orb = 2
	second.pierce = 1

	var tally := AbilityEffectTally.from_effects([first, second] as Array[AbilityUpgradeEffect])

	assert_eq(tally.sparks_per_orb, 2)
	assert_eq(tally.spark_pierce, 1)
	assert_eq(tally.spark_souls_params, _params)
