extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): M1 bis M4 des Inventars in PLAN.md,
# `updateMovement`, `decideKeepDistanceStep`, `normalizedDirection` und `containWithinArena`. Die
# Erwartungen sind von Hand aus den Regeln der Referenz gerechnet.

const WORLD: Vector2 = Vector2(3000.0, 1688.0)


func test_the_direction_points_from_the_enemy_to_the_player_with_length_one() -> void:
	var direction := EnemySteering.direction_to(Vector2(100.0, 100.0), Vector2(400.0, 500.0))

	assert_almost_eq(direction.x, 0.6, 0.0001)
	assert_almost_eq(direction.y, 0.8, 0.0001)


func test_on_the_same_spot_the_direction_is_up() -> void:
	# normalizedDirection: "if (distance === 0) return { x: 0, y: -1 }".
	assert_eq(EnemySteering.direction_to(Vector2(5.0, 5.0), Vector2(5.0, 5.0)), Vector2(0.0, -1.0))


func test_a_chaser_walks_straight_at_the_player_by_speed_times_time() -> void:
	# 240 Einheiten pro Sekunde, 0,5 s, Richtung (0,6; 0,8): 72 und 96.
	var moved := EnemySteering.chase(Vector2(100.0, 100.0), Vector2(400.0, 500.0), 240.0, 0.5)

	assert_almost_eq(moved.x, 172.0, 0.001)
	assert_almost_eq(moved.y, 196.0, 0.001)


func test_a_chaser_on_the_player_moves_up() -> void:
	var moved := EnemySteering.chase(Vector2(100.0, 100.0), Vector2(100.0, 100.0), 100.0, 1.0)

	assert_eq(moved, Vector2(100.0, 0.0))


func test_too_far_away_means_forward() -> void:
	# preferredRangePx 850, Hysterese 15: über 865 vorwärts.
	assert_eq(
		EnemySteering.decide_keep_distance_step(865.1, 850.0, 15.0),
		EnemySteering.DistanceStep.FORWARD
	)


func test_too_close_means_back() -> void:
	assert_eq(
		EnemySteering.decide_keep_distance_step(834.9, 850.0, 15.0), EnemySteering.DistanceStep.BACK
	)


func test_inside_the_band_including_its_edges_the_enemy_holds() -> void:
	for distance: float in [835.0, 850.0, 865.0]:
		assert_eq(
			EnemySteering.decide_keep_distance_step(distance, 850.0, 15.0),
			EnemySteering.DistanceStep.HOLD,
			"Abstand %s" % distance
		)


func test_the_band_comes_from_the_hysteresis_parameter() -> void:
	# Mit Hysterese 40 ist 880 noch im Band, mit 15 nicht.
	assert_eq(
		EnemySteering.decide_keep_distance_step(880.0, 850.0, 40.0), EnemySteering.DistanceStep.HOLD
	)
	assert_eq(
		EnemySteering.decide_keep_distance_step(820.0, 850.0, 40.0), EnemySteering.DistanceStep.HOLD
	)


func test_keeping_distance_walks_forward_when_too_far() -> void:
	# Abstand 1000 > 865: vorwärts, 110 Einheiten pro Sekunde, 1 s, Richtung (1, 0).
	var moved := EnemySteering.keep_distance(
		Vector2(0.0, 500.0), Vector2(1000.0, 500.0), 110.0, 1.0, 850.0, 15.0, true
	)

	assert_almost_eq(moved.x, 110.0, 0.001)
	assert_almost_eq(moved.y, 500.0, 0.001)


func test_keeping_distance_walks_back_when_too_close() -> void:
	var moved := EnemySteering.keep_distance(
		Vector2(500.0, 500.0), Vector2(800.0, 500.0), 110.0, 1.0, 850.0, 15.0, true
	)

	assert_almost_eq(moved.x, 390.0, 0.001)


func test_keeping_distance_stands_inside_the_band() -> void:
	var moved := EnemySteering.keep_distance(
		Vector2(0.0, 500.0), Vector2(850.0, 500.0), 110.0, 1.0, 850.0, 15.0, true
	)

	assert_eq(moved, Vector2(0.0, 500.0))


func test_before_entering_the_world_a_too_close_enemy_still_walks_in() -> void:
	# "Vor dem ersten Betreten der Arena immer hineinlaufen": zu nah, aber vorwärts.
	var moved := EnemySteering.keep_distance(
		Vector2(-80.0, 500.0), Vector2(200.0, 500.0), 110.0, 1.0, 850.0, 15.0, false
	)

	assert_almost_eq(moved.x, 30.0, 0.001)


func test_inside_the_world_means_the_whole_circle_is_inside() -> void:
	assert_true(EnemySteering.is_inside_world(Vector2(24.0, 24.0), 24.0, WORLD))
	assert_true(EnemySteering.is_inside_world(Vector2(2976.0, 1664.0), 24.0, WORLD))
	assert_false(EnemySteering.is_inside_world(Vector2(23.9, 500.0), 24.0, WORLD))
	assert_false(EnemySteering.is_inside_world(Vector2(500.0, 23.9), 24.0, WORLD))
	assert_false(EnemySteering.is_inside_world(Vector2(2976.1, 500.0), 24.0, WORLD))
	assert_false(EnemySteering.is_inside_world(Vector2(500.0, 1664.1), 24.0, WORLD))


func test_an_enemy_that_never_entered_is_not_held_in_the_world() -> void:
	var position := Vector2(-80.0, 1800.0)

	assert_eq(EnemySteering.contain(position, 24.0, WORLD, false), position)


func test_an_enemy_that_entered_is_held_on_both_axes_and_both_sides() -> void:
	assert_eq(
		EnemySteering.contain(Vector2(-5.0, 2000.0), 24.0, WORLD, true), Vector2(24.0, 1664.0)
	)
	assert_eq(
		EnemySteering.contain(Vector2(3100.0, -40.0), 24.0, WORLD, true), Vector2(2976.0, 24.0)
	)


func test_an_enemy_inside_the_world_stays_where_it_is() -> void:
	var position := Vector2(1500.0, 800.0)

	assert_eq(EnemySteering.contain(position, 24.0, WORLD, true), position)
