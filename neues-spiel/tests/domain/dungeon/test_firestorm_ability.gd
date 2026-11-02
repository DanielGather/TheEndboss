extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 9 und 17.15): Der Takt des Feuersturms. Der Wirbel tickt, der Puls
# dehnt sich aus, trifft am Höhepunkt jeden Gegner in der Fläche einmal und saugt die Getroffenen
# beim Zurückziehen zur Figur, nie über die Mitte hinaus.

const TOLERANCE: float = 0.001

var _ability: FirestormAbility
var _stats: FirestormStats
var _rng: RandomNumberGenerator


func before_each() -> void:
	_ability = FirestormAbility.new()
	_stats = FirestormStats.new()
	_stats.damage_per_tick = 10.0
	_stats.tick_interval_ms = 400.0
	_stats.radius_px = 140.0
	_stats.vulnerability_percent = 15.0
	_stats.pulse_damage = 30.0
	_stats.pulse_interval_ms = 4000.0
	_stats.pulse_scale = 2.5
	_stats.pulse_out_ms = 300.0
	_stats.pulse_back_ms = 500.0
	_stats.pull_px = 30.0
	_stats.crit_chance = 0.0
	_stats.crit_damage = 2.0
	_rng = RandomNumberGenerator.new()
	_rng.seed = 1


func _enemy(enemy_id: String, x: float) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, Vector2(x, 0.0), 20.0)


func _run(duration_ms: float, enemies: Array[TargetCandidate]) -> Array[FirestormStep]:
	var steps: Array[FirestormStep] = []
	for frame in roundi(duration_ms / 20.0):
		steps.append(_ability.advance(20.0, Vector2.ZERO, _stats, enemies, _rng))
	return steps


func _count_hits(steps: Array[FirestormStep], enemy_id: String, pulse: bool) -> int:
	var count := 0
	for step in steps:
		for hit in step.pulse_hits if pulse else step.tick_hits:
			count += 1 if hit.target_id == enemy_id else 0
	return count


func test_the_swirl_ticks_at_its_interval_on_enemies_in_the_radius() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("inside", 100.0), _enemy("outside", 300.0)]

	var steps := _run(1000.0, enemies)

	assert_eq(_count_hits(steps, "inside", false), 3, "bei 0, 400 und 800 ms")
	assert_eq(_count_hits(steps, "outside", false), 0)
	assert_almost_eq(steps[0].tick_hits[0].amount, 10.0, TOLERANCE)


func test_the_pulse_starts_at_once_and_grows_to_the_scale_in_the_out_time() -> void:
	var steps := _run(300.0, [] as Array[TargetCandidate])

	assert_eq(_ability.get_phase(), FirestormAbility.Phase.BACK, "nach 300 ms am Höhepunkt")
	assert_true(steps[steps.size() - 1].reached_peak)
	assert_almost_eq(steps[7].scale, 1.0 + 1.5 * (8 * 20.0 / 300.0), 0.1)


func test_the_pulse_hits_every_enemy_in_the_big_area_once_at_the_peak() -> void:
	var enemies: Array[TargetCandidate] = [
		_enemy("near", 100.0), _enemy("mid", 300.0), _enemy("far", 400.0)
	]

	var steps := _run(900.0, enemies)

	assert_eq(_count_hits(steps, "near", true), 1)
	assert_eq(_count_hits(steps, "mid", true), 1, "300 liegt in 140 mal 2,5 plus Gegnerradius")
	assert_eq(_count_hits(steps, "far", true), 0, "400 liegt außerhalb")


func test_the_pulse_hits_a_second_time_only_with_the_next_pulse() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("near", 100.0)]

	var steps := _run(8500.0, enemies)

	assert_eq(_count_hits(steps, "near", true), 3, "bei 300 ms, 4300 ms und 8300 ms")


func test_enemies_hit_by_the_pulse_are_pulled_to_the_figure_while_it_contracts() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("near", 100.0), _enemy("untouched", 600.0)]

	var steps := _run(800.0, enemies)

	var pulled_total := 0.0
	for step in steps:
		pulled_total += step.pulls.get("near", Vector2.ZERO).length()
		assert_false(step.pulls.has("untouched"))
	assert_almost_eq(pulled_total, 30.0, 1.5, "insgesamt etwa pull_px")


func test_the_pull_never_goes_past_the_center() -> void:
	var close := _enemy("close", 5.0)
	var enemies: Array[TargetCandidate] = [close]

	for frame in 40:
		var step := _ability.advance(20.0, Vector2.ZERO, _stats, enemies, _rng)
		close.position += step.pulls.get("close", Vector2.ZERO)

	assert_gte(close.position.x, -0.001, "nie auf die andere Seite der Mitte")
	assert_lt(close.position.x, 5.0, "aber gezogen")


func test_after_the_pulse_the_scale_is_back_to_one() -> void:
	_run(900.0, [] as Array[TargetCandidate])

	assert_eq(_ability.get_phase(), FirestormAbility.Phase.IDLE)
	assert_eq(_ability.get_scale(_stats), 1.0)


func test_ticks_and_the_pulse_crit_with_the_crit_chance() -> void:
	_stats.crit_chance = 1.0
	var enemies: Array[TargetCandidate] = [_enemy("near", 100.0)]

	var steps := _run(400.0, enemies)

	assert_almost_eq(steps[0].tick_hits[0].amount, 20.0, TOLERANCE)
	assert_true(steps[0].tick_hits[0].is_crit)


func test_the_cooldown_to_show_is_the_one_of_the_pulse() -> void:
	_run(100.0, [] as Array[TargetCandidate])

	assert_gt(_ability.get_cooldown().get_remaining_ms(), 3000.0)
