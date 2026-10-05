extends GutTest

# Zu bossMover.ts (TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu, die Erwartung
# von Hand gerechnet. Arena 1000 x 800, Tempo 100, Anfahrzeit 0,5 s: in 100 ms ändert sich die
# Geschwindigkeit um höchstens 100 / 0,5 * 0,1 = 20 (siehe `BossMoverFixture`). Hier: Zustand,
# Anfahren und Fahren zum Ziel; Zielwahl in `test_boss_mover_targets.gd`, Telegraph, Rand und
# Figur in `test_boss_mover_edges.gd`.

const START: Vector2 = Vector2(100.0, 100.0)


func _tick(state: BossMoverState, delta_ms: float, multiplier: float = 1.0) -> BossMoverState:
	return BossMoverFixture.tick(state, delta_ms, false, multiplier)


# --- Zustand ---


func test_a_new_state_stands_still_and_wanders_to_where_it_is() -> void:
	var state := BossMoverState.create_at(Vector2(300.0, 400.0))

	assert_eq(state.position, Vector2(300.0, 400.0))
	assert_eq(state.velocity, Vector2.ZERO)
	assert_eq(state.mode, BossMoverState.Mode.WANDERING)
	assert_eq(state.target, Vector2(300.0, 400.0))


func test_a_state_keeps_the_values_it_was_given() -> void:
	var state := BossMoverState.create(
		Vector2(1.0, 2.0), Vector2(3.0, 4.0), BossMoverState.Mode.TELEGRAPHING, Vector2(5.0, 6.0)
	)

	assert_eq(state.position, Vector2(1.0, 2.0))
	assert_eq(state.velocity, Vector2(3.0, 4.0))
	assert_eq(state.mode, BossMoverState.Mode.TELEGRAPHING)
	assert_eq(state.target, Vector2(5.0, 6.0))


# --- Anfahren ---


func test_from_a_stop_the_boss_speeds_up_by_the_limit_of_one_step() -> void:
	# 100 ms: Geschwindigkeit 0 -> 20 in x, Weg 20 * 0,1 = 2.
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(500.0, 100.0))

	var next := _tick(state, 100.0)

	assert_almost_eq(next.velocity.x, 20.0, 0.0001)
	assert_almost_eq(next.velocity.y, 0.0, 0.0001)
	assert_almost_eq(next.position.x, 102.0, 0.0001)
	assert_almost_eq(next.position.y, 100.0, 0.0001)


func test_the_speed_keeps_growing_over_the_next_steps() -> void:
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(500.0, 100.0))

	state = _tick(state, 100.0)
	state = _tick(state, 100.0)

	# Zweiter Schritt: Geschwindigkeit 40, Weg 4: Position 102 + 4.
	assert_almost_eq(state.velocity.x, 40.0, 0.0001)
	assert_almost_eq(state.position.x, 106.0, 0.0001)


func test_the_boss_reaches_full_speed_but_not_more() -> void:
	# 500 ms: Grenze 100, die Wunschgeschwindigkeit 100 ist erreicht; Weg 100 * 0,5 = 50.
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(500.0, 100.0))

	var next := _tick(state, 500.0)

	assert_almost_eq(next.velocity.x, 100.0, 0.0001)
	assert_almost_eq(next.position.x, 150.0, 0.0001)
	var faster := _tick(next, 500.0)
	assert_almost_eq(faster.velocity.x, 100.0, 0.0001)


func test_the_boss_drives_toward_its_target_on_both_axes() -> void:
	# Ziel (400, 500) von (100, 100): Richtung (0,6; 0,8) bei Entfernung 500. In 500 ms erreicht
	# jede Achse die Wunschgeschwindigkeit (60; 80), der Weg ist (30; 40).
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(400.0, 500.0))

	var next := _tick(state, 500.0)

	assert_almost_eq(next.velocity.x, 60.0, 0.0001)
	assert_almost_eq(next.velocity.y, 80.0, 0.0001)
	assert_almost_eq(next.position.x, 130.0, 0.0001)
	assert_almost_eq(next.position.y, 140.0, 0.0001)


func test_a_target_to_the_left_and_above_drives_the_other_way() -> void:
	var state := BossMoverFixture.wandering(
		Vector2(700.0, 600.0), Vector2.ZERO, Vector2(400.0, 200.0)
	)

	var next := _tick(state, 500.0)

	# Richtung (-0,6; -0,8): Wunschgeschwindigkeit (-60; -80), Weg (-30; -40).
	assert_almost_eq(next.velocity.x, -60.0, 0.0001)
	assert_almost_eq(next.velocity.y, -80.0, 0.0001)
	assert_almost_eq(next.position.x, 670.0, 0.0001)
	assert_almost_eq(next.position.y, 560.0, 0.0001)


func test_a_moving_boss_turns_toward_a_new_target_step_by_step() -> void:
	# Fährt nach rechts (100, 0), das Ziel liegt links: Die Geschwindigkeit sinkt um 20 pro 100 ms.
	var state := BossMoverFixture.wandering(
		Vector2(500.0, 400.0), Vector2(100.0, 0.0), Vector2(100.0, 400.0)
	)

	var next := _tick(state, 100.0)

	assert_almost_eq(next.velocity.x, 80.0, 0.0001)
	assert_almost_eq(next.position.x, 508.0, 0.0001)


func test_the_boss_keeps_its_target_while_driving() -> void:
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(500.0, 100.0))

	var next := _tick(state, 100.0)

	assert_eq(next.mode, BossMoverState.Mode.WANDERING)
	assert_eq(next.target, Vector2(500.0, 100.0))


# --- Tempo-Faktor (die Wut des Warlock) ---


func test_the_speed_factor_scales_the_wish_speed_and_the_acceleration() -> void:
	# Faktor 2,5: Wunschgeschwindigkeit 250, Grenze 250 / 0,5 * 0,1 = 50 je 100 ms.
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(900.0, 100.0))

	var next := _tick(state, 100.0, 2.5)

	assert_almost_eq(next.velocity.x, 50.0, 0.0001)
	assert_almost_eq(next.position.x, 105.0, 0.0001)


func test_the_speed_factor_caps_the_speed_at_the_scaled_wish() -> void:
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(900.0, 100.0))

	var next := _tick(state, 1000.0, 2.5)

	assert_almost_eq(next.velocity.x, 250.0, 0.0001)


func test_a_factor_of_one_changes_nothing() -> void:
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(900.0, 100.0))

	var plain := _tick(state, 100.0)
	var factor_one := _tick(state, 100.0, 1.0)

	assert_eq(plain.velocity, factor_one.velocity)
	assert_eq(plain.position, factor_one.position)


# --- Zeit ---


func test_no_time_changes_nothing() -> void:
	var state := BossMoverFixture.wandering(
		Vector2(300.0, 300.0), Vector2(30.0, 40.0), Vector2(800.0, 600.0)
	)

	var next := _tick(state, 0.0)

	assert_eq(next.velocity, Vector2(30.0, 40.0))
	assert_eq(next.position, Vector2(300.0, 300.0))


func test_a_step_gives_a_new_state_and_leaves_the_old_one() -> void:
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(500.0, 100.0))

	var next := _tick(state, 100.0)

	assert_not_same(next, state)
	assert_eq(state.position, START)
	assert_eq(state.velocity, Vector2.ZERO)
	assert_eq(state.target, Vector2(500.0, 100.0))
