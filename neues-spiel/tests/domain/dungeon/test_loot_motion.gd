extends GutTest

# Portiert aus expOrbFx.test.ts (TheIdle, features/effects/effects/), 11 Tests, aus Phase 9
# vorgezogen (die Orbs und Drops des Dungeons brauchen die Bewegung schon in 8b). `toBeCloseTo`
# (5 Nachkommastellen) wird `assert_almost_eq` mit 0,0001 bzw. 0,001 (32 Bit, PATTERNS 28).

# computeOrbPopPosition


func test_starts_exactly_at_from_and_ends_exactly_at_to() -> void:
	var start := LootMotion.get_pop_position(
		0.0, 300.0, 20.0, Vector2(100.0, 200.0), Vector2(140.0, 180.0)
	)
	assert_almost_eq(start.x, 100.0, 0.001)
	assert_almost_eq(start.y, 200.0, 0.001)
	assert_false(LootMotion.is_pop_done(0.0, 300.0))

	var end := LootMotion.get_pop_position(
		300.0, 300.0, 20.0, Vector2(100.0, 200.0), Vector2(140.0, 180.0)
	)
	assert_almost_eq(end.x, 140.0, 0.001)
	assert_almost_eq(end.y, 180.0, 0.001)
	assert_true(LootMotion.is_pop_done(300.0, 300.0))


func test_arcs_up_by_the_arc_height_in_the_middle() -> void:
	var linear_mid_y := 200.0 + (180.0 - 200.0) * 0.5
	var mid := LootMotion.get_pop_position(
		150.0, 300.0, 20.0, Vector2(100.0, 200.0), Vector2(140.0, 180.0)
	)

	assert_lt(mid.y, linear_mid_y)


func test_is_done_at_once_with_a_duration_of_zero_or_below() -> void:
	var result := LootMotion.get_pop_position(0.0, 0.0, 20.0, Vector2.ZERO, Vector2(50.0, 50.0))

	assert_true(LootMotion.is_pop_done(0.0, 0.0))
	assert_eq(result, Vector2(50.0, 50.0))


# computeOrbBobOffset


func test_the_bob_is_zero_with_a_period_of_zero_or_below() -> void:
	assert_eq(LootMotion.get_bob_offset(100.0, 5.0, 0.0, 0.0), 0.0)


func test_the_bob_stays_within_the_amplitude() -> void:
	for elapsed_ms in range(0, 2000, 37):
		assert_lte(absf(LootMotion.get_bob_offset(float(elapsed_ms), 3.0, 900.0, 1.2)), 3.0 + 1e-9)


func test_the_phase_offset_shifts_the_curve() -> void:
	var first := LootMotion.get_bob_offset(100.0, 3.0, 900.0, 0.0)
	var second := LootMotion.get_bob_offset(100.0, 3.0, 900.0, PI)

	assert_almost_eq(first, -second, 0.0001)


# computeOrbMagnetStep


func test_the_magnet_accelerates_toward_the_target_and_caps_at_max_speed() -> void:
	var step := LootMotion.magnet_step(
		Vector2.ZERO, 0.0, Vector2(1000.0, 0.0), 1400.0, 900.0, 12.0, 1.0 / 60.0
	)
	assert_gt(step.speed, 0.0)
	assert_lte(step.speed, 900.0)
	assert_gt(step.position.x, 0.0)
	assert_false(step.reached)

	var speed := 0.0
	for index in 100:
		speed = (
			LootMotion
			. magnet_step(
				Vector2.ZERO, speed, Vector2(100000.0, 0.0), 1400.0, 900.0, 12.0, 1.0 / 60.0
			)
			. speed
		)
	assert_almost_eq(speed, 900.0, 0.0001)


func test_reached_only_when_the_target_is_really_reached() -> void:
	var far := LootMotion.magnet_step(
		Vector2.ZERO, 500.0, Vector2(13.0, 0.0), 1400.0, 900.0, 12.0, 1.0 / 60.0
	)
	assert_false(far.reached)

	var close := LootMotion.magnet_step(
		Vector2.ZERO, 500.0, Vector2(5.0, 0.0), 1400.0, 900.0, 12.0, 1.0 / 60.0
	)
	assert_true(close.reached)
	assert_eq(close.position, Vector2(5.0, 0.0))


# decideOrbSpawn


func test_no_merge_below_the_maximum() -> void:
	assert_eq(LootMotion.get_merge_index(0, 60), -1)
	assert_eq(LootMotion.get_merge_index(59, 60), -1)


func test_merges_into_the_last_orb_at_the_maximum() -> void:
	assert_eq(LootMotion.get_merge_index(60, 60), 59)


func test_no_xp_is_lost_when_merging() -> void:
	var max_alive := 5
	var orbs: Array[int] = []
	var total_spawned := 0
	for index in 50:
		var xp_reward := 10 + index
		total_spawned += xp_reward
		var merge_index := LootMotion.get_merge_index(orbs.size(), max_alive)
		if merge_index >= 0:
			orbs[merge_index] += xp_reward
		else:
			orbs.append(xp_reward)

	assert_lte(orbs.size(), max_alive)
	var total_held := 0
	for xp_reward in orbs:
		total_held += xp_reward
	assert_eq(total_held, total_spawned)


# Zusätze


func test_the_magnet_step_never_overshoots_the_target() -> void:
	# 900 Einheiten pro Sekunde, 1 s, Ziel 20 entfernt (über der Reichweite 12): landet genau dort.
	var step := LootMotion.magnet_step(
		Vector2.ZERO, 900.0, Vector2(20.0, 0.0), 1400.0, 900.0, 12.0, 1.0
	)

	assert_eq(step.position, Vector2(20.0, 0.0))
	assert_false(step.reached)


func test_with_a_maximum_of_zero_nothing_is_merged_into_nothing() -> void:
	assert_eq(LootMotion.get_merge_index(0, 0), -1)


func test_after_the_pop_the_position_stays_at_the_target() -> void:
	var late := LootMotion.get_pop_position(
		450.0, 300.0, 20.0, Vector2(100.0, 200.0), Vector2(140.0, 180.0)
	)

	assert_almost_eq(late.x, 140.0, 0.001)
	assert_almost_eq(late.y, 180.0, 0.001)


func test_the_target_counts_as_reached_exactly_at_the_reach_distance() -> void:
	var at_reach := LootMotion.magnet_step(
		Vector2.ZERO, 0.0, Vector2(12.0, 0.0), 1400.0, 900.0, 12.0, 0.016
	)
	var beyond := LootMotion.magnet_step(
		Vector2.ZERO, 0.0, Vector2(12.5, 0.0), 1400.0, 900.0, 12.0, 0.016
	)

	assert_true(at_reach.reached)
	assert_false(beyond.reached)
