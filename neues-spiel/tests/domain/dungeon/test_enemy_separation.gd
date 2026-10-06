extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): M5 des Inventars in PLAN.md,
# `resolveEnemyCollisions` und `separatePair`. Erwartungen von Hand gerechnet.


func _separate(
	positions: Array[Vector2], radii: Array[float], fixed: Array[bool] = [], seed_value: int = 1
) -> PackedVector2Array:
	var fixed_flags := PackedByteArray()
	for index in positions.size():
		fixed_flags.append(1 if index < fixed.size() and fixed[index] else 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return EnemySeparation.separate(
		PackedVector2Array(positions), PackedFloat32Array(radii), fixed_flags, rng
	)


func test_two_overlapping_enemies_each_move_half_of_the_overlap_apart() -> void:
	# Radien 24 und 24, Abstand 30: Überlappung 18, je 9 auseinander.
	var moved := _separate([Vector2(100.0, 100.0), Vector2(130.0, 100.0)], [24.0, 24.0])

	assert_almost_eq(moved[0].x, 91.0, 0.001)
	assert_almost_eq(moved[1].x, 139.0, 0.001)
	assert_almost_eq(moved[0].y, 100.0, 0.001)
	assert_almost_eq(moved[1].y, 100.0, 0.001)


func test_the_push_follows_the_line_between_the_centres() -> void:
	# Abstand 10 diagonal (6, 8), Radien 10 und 5: Überlappung 5, je 2,5 entlang (0,6; 0,8).
	var moved := _separate([Vector2(0.0, 0.0), Vector2(6.0, 8.0)], [10.0, 5.0])

	assert_almost_eq(moved[0].x, -1.5, 0.001)
	assert_almost_eq(moved[0].y, -2.0, 0.001)
	assert_almost_eq(moved[1].x, 7.5, 0.001)
	assert_almost_eq(moved[1].y, 10.0, 0.001)


func test_enemies_that_just_touch_or_are_apart_stay_where_they_are() -> void:
	var touching := _separate([Vector2(0.0, 0.0), Vector2(48.0, 0.0)], [24.0, 24.0])
	var apart := _separate([Vector2(0.0, 0.0), Vector2(60.0, 0.0)], [24.0, 24.0])

	assert_eq(touching, PackedVector2Array([Vector2(0.0, 0.0), Vector2(48.0, 0.0)]))
	assert_eq(apart, PackedVector2Array([Vector2(0.0, 0.0), Vector2(60.0, 0.0)]))


func test_a_fixed_enemy_does_not_move_and_the_other_takes_the_whole_overlap() -> void:
	var first_fixed := _separate(
		[Vector2(100.0, 0.0), Vector2(130.0, 0.0)], [24.0, 24.0], [true, false]
	)
	var second_fixed := _separate(
		[Vector2(100.0, 0.0), Vector2(130.0, 0.0)], [24.0, 24.0], [false, true]
	)

	assert_eq(first_fixed[0], Vector2(100.0, 0.0))
	assert_almost_eq(first_fixed[1].x, 148.0, 0.001)
	assert_almost_eq(second_fixed[0].x, 82.0, 0.001)
	assert_eq(second_fixed[1], Vector2(130.0, 0.0))


func test_two_fixed_enemies_both_stay() -> void:
	var moved := _separate([Vector2(100.0, 0.0), Vector2(130.0, 0.0)], [24.0, 24.0], [true, true])

	assert_eq(moved, PackedVector2Array([Vector2(100.0, 0.0), Vector2(130.0, 0.0)]))


func test_on_the_same_spot_they_are_pushed_apart_in_a_random_direction() -> void:
	var moved := _separate([Vector2(500.0, 500.0), Vector2(500.0, 500.0)], [24.0, 24.0], [], 7)
	var twin := RandomNumberGenerator.new()
	twin.seed = 7
	var angle := twin.randf() * TAU
	var normal := Vector2(cos(angle), sin(angle))

	assert_almost_eq(moved[0].distance_to(moved[1]), 48.0, 0.001)
	assert_almost_eq(moved[1].x, 500.0 + normal.x * 24.0, 0.001)
	assert_almost_eq(moved[1].y, 500.0 + normal.y * 24.0, 0.001)


func test_the_random_direction_depends_on_the_generator() -> void:
	var first := _separate([Vector2.ZERO, Vector2.ZERO], [10.0, 10.0], [], 1)
	var second := _separate([Vector2.ZERO, Vector2.ZERO], [10.0, 10.0], [], 2)

	assert_ne(first[1], second[1])


func test_without_a_coincident_pair_no_random_number_is_used() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var state_before := rng.state
	EnemySeparation.separate(
		PackedVector2Array([Vector2.ZERO, Vector2(5.0, 0.0)]),
		PackedFloat32Array([10.0, 10.0]),
		PackedByteArray([0, 0]),
		rng
	)

	assert_eq(rng.state, state_before)


func test_pairs_are_resolved_one_after_another_with_the_moved_positions() -> void:
	# Drei in einer Reihe, Radius 10, Abstände 15: Paar (0,1) schiebt je 2,5 → -2,5 und 17,5;
	# Paar (0,2): Abstand 32,5, nichts; Paar (1,2): Abstand 12,5, je 3,75 → 13,75 und 33,75.
	var moved := _separate(
		[Vector2(0.0, 0.0), Vector2(15.0, 0.0), Vector2(30.0, 0.0)], [10.0, 10.0, 10.0]
	)

	assert_almost_eq(moved[0].x, -2.5, 0.001)
	assert_almost_eq(moved[1].x, 13.75, 0.001)
	assert_almost_eq(moved[2].x, 33.75, 0.001)


func test_the_input_positions_stay_unchanged() -> void:
	var positions := PackedVector2Array([Vector2(100.0, 0.0), Vector2(130.0, 0.0)])
	var rng := RandomNumberGenerator.new()

	EnemySeparation.separate(
		positions, PackedFloat32Array([24.0, 24.0]), PackedByteArray([0, 0]), rng
	)

	assert_eq(positions, PackedVector2Array([Vector2(100.0, 0.0), Vector2(130.0, 0.0)]))
