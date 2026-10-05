extends GutTest

# Zu bossMover.ts (TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu. Zielwahl:
# Arena 1000 x 800, Boss-Radius 50, Rand 40: Ziele liegen in x von 90 bis 910 und in y von 90 bis
# 710, mindestens 300 vom Standort entfernt, sonst gilt die weiteste Ecke. Ein Versuch würfelt erst
# x, dann y: `90 + r * 820` und `90 + r * 620`.
#
# Seeds (mit einem Einmal-Skript abgelesen, Standort (100, 100)): Seed 1:  erster Wurf
# (0,3295590877533; 0,27659484744072) -> Ziel (360,238; 261,489), gilt sofort (Abstand 306,3). Seed
# 13: erster Versuch (0,0621; 0,3582) -> (140,9; 312,1), Abstand 216 < 300, abgelehnt; zweiter
# Versuch (0,47957; 0,51865) -> (483,25; 411,56), Abstand 494, gilt. Seed 58: drei Versuche:
# (0,1071; 0,3548) -> (177,8; 310,0) Abstand 224 und (0,1417; 0,0414) -> (206,2; 115,7) Abstand 106
# werden abgelehnt, der dritte (0,74119; 0,2044) -> (697,78; 216,73) Abstand 609 gilt.

const START: Vector2 = Vector2(100.0, 100.0)


## Ein Boss, der sein Ziel erreicht hat (Standort = Ziel): Der nächste Schritt wählt ein neues.
func _arrived_state() -> BossMoverState:
	return BossMoverState.create_at(START)


func _target_after_one_tick(state: BossMoverState, rng: RandomNumberGenerator) -> Vector2:
	return BossMoverFixture.tick(state, 0.0, false, 1.0, null, rng).target


func _is_in_the_margin(point: Vector2) -> bool:
	return (
		point.x >= BossMoverFixture.MIN_X
		and point.x <= BossMoverFixture.MAX_X
		and point.y >= BossMoverFixture.MIN_Y
		and point.y <= BossMoverFixture.MAX_Y
	)


# --- Wann ein Ziel gewählt wird ---


func test_a_new_boss_picks_a_target_at_once() -> void:
	var target := _target_after_one_tick(_arrived_state(), BossMoverFixture.seeded(1))

	assert_ne(target, START)


func test_a_target_that_is_not_reached_is_kept_and_nothing_is_rolled() -> void:
	var rng := BossMoverFixture.seeded(1)
	var twin := BossMoverFixture.seeded(1)
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(500.0, 100.0))

	var next := BossMoverFixture.tick(state, 100.0, false, 1.0, null, rng)

	assert_eq(next.target, Vector2(500.0, 100.0))
	assert_eq(rng.randf(), twin.randf(), "ein Ziel, das gilt, verbraucht keinen Wurf")


func test_a_target_at_the_reached_distance_counts_as_reached() -> void:
	# Ziel genau 4 entfernt: erreicht, also ein neues.
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(104.0, 100.0))

	var target := _target_after_one_tick(state, BossMoverFixture.seeded(1))

	assert_ne(target, Vector2(104.0, 100.0))


func test_a_target_just_beyond_the_reached_distance_is_kept() -> void:
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(104.5, 100.0))

	var target := _target_after_one_tick(state, BossMoverFixture.seeded(1))

	assert_eq(target, Vector2(104.5, 100.0))


func test_the_reached_distance_comes_from_the_config() -> void:
	# Mit 50 gilt ein Ziel in 30 Entfernung als erreicht, mit den 4 der Fixture nicht.
	var config := BossMoverFixture.build_config()
	config.target_reached_distance = 50.0
	var state := BossMoverFixture.wandering(START, Vector2.ZERO, Vector2(130.0, 100.0))

	var next := BossMoverFixture.tick(
		state, 0.0, false, 1.0, null, BossMoverFixture.seeded(1), config
	)

	assert_ne(next.target, Vector2(130.0, 100.0))


# --- Wie das Ziel gewürfelt wird ---


func test_the_first_attempt_is_x_then_y_in_the_margin() -> void:
	# Seed 1: x = 90 + 0,3295590877533 * 820, y = 90 + 0,27659484744072 * 620.
	var target := _target_after_one_tick(_arrived_state(), BossMoverFixture.seeded(1))

	assert_almost_eq(target.x, 360.2385, 0.01)
	assert_almost_eq(target.y, 261.4888, 0.01)


func test_a_target_too_close_is_rolled_again() -> void:
	# Seed 13: Der erste Versuch (140,9; 312,1) liegt 216 entfernt und wird abgelehnt; der zweite
	# (483,25; 411,56) gilt.
	var target := _target_after_one_tick(_arrived_state(), BossMoverFixture.seeded(13))

	assert_almost_eq(target.x, 483.2527, 0.01)
	assert_almost_eq(target.y, 411.5611, 0.01)


func test_a_third_attempt_can_be_the_one_that_counts() -> void:
	var target := _target_after_one_tick(_arrived_state(), BossMoverFixture.seeded(58))

	assert_almost_eq(target.x, 697.78, 0.01)
	assert_almost_eq(target.y, 216.73, 0.01)


func test_picking_a_target_uses_exactly_the_rolls_of_the_attempts() -> void:
	# Seed 1: ein Versuch, zwei Würfe. Danach liefert der Generator den dritten Wurf des Zwillings.
	var rng := BossMoverFixture.seeded(1)
	var twin := BossMoverFixture.seeded(1)
	twin.randf()
	twin.randf()

	_target_after_one_tick(_arrived_state(), rng)

	assert_eq(rng.randf(), twin.randf())


func test_two_attempts_use_four_rolls() -> void:
	var rng := BossMoverFixture.seeded(13)
	var twin := BossMoverFixture.seeded(13)
	for roll in 4:
		twin.randf()

	_target_after_one_tick(_arrived_state(), rng)

	assert_eq(rng.randf(), twin.randf())


func test_every_picked_target_lies_in_the_margin_and_far_enough_away() -> void:
	for seed_value in range(1, 200):
		var target := _target_after_one_tick(_arrived_state(), BossMoverFixture.seeded(seed_value))

		assert_true(_is_in_the_margin(target), "Seed %d: %s" % [seed_value, target])
		assert_gte(target.distance_to(START), 300.0, "Seed %d: %s" % [seed_value, target])


func test_the_margin_uses_the_boss_radius_plus_the_edge_margin() -> void:
	# Mit Rand 200 liegen alle Ziele in x von 250 bis 750 und in y von 250 bis 550.
	var config := BossMoverFixture.build_config()
	config.edge_margin = 200.0
	config.min_target_distance = 0.0
	for seed_value in range(1, 60):
		var next := BossMoverFixture.tick(
			BossMoverState.create_at(Vector2(500.0, 400.0)),
			0.0,
			false,
			1.0,
			null,
			BossMoverFixture.seeded(seed_value),
			config
		)

		assert_between(next.target.x, 250.0, 750.0, "Seed %d" % seed_value)
		assert_between(next.target.y, 250.0, 550.0, "Seed %d" % seed_value)


func test_a_target_exactly_at_the_minimum_distance_counts() -> void:
	# Der Mindestabstand ist genau der Abstand des ersten Versuchs von Seed 13 (140,9; 312,1): Er
	# gilt (`>=`), der zweite Versuch kommt nicht zum Zug. Die Rechnung des Tests ist die der
	# Beschreibung oben: 90 + Wurf * 820, 90 + Wurf * 620.
	var twin := BossMoverFixture.seeded(13)
	var first_attempt := Vector2(90.0 + twin.randf() * 820.0, 90.0 + twin.randf() * 620.0)
	var config := BossMoverFixture.build_config()
	config.min_target_distance = first_attempt.distance_to(START)

	var next := BossMoverFixture.tick(
		_arrived_state(), 0.0, false, 1.0, null, BossMoverFixture.seeded(13), config
	)

	assert_eq(next.target, first_attempt)


func test_the_minimum_distance_comes_from_the_config() -> void:
	# Ohne Mindestabstand gilt schon der erste Versuch des Seeds 13 (140,9; 312,1).
	var config := BossMoverFixture.build_config()
	config.min_target_distance = 0.0

	var next := BossMoverFixture.tick(
		_arrived_state(), 0.0, false, 1.0, null, BossMoverFixture.seeded(13), config
	)

	assert_almost_eq(next.target.x, 140.9, 0.1)
	assert_almost_eq(next.target.y, 312.1, 0.1)


# --- Die weiteste Ecke ---


func test_without_a_far_enough_target_the_farthest_corner_applies() -> void:
	# Mindestabstand 5000 passt in keine Arena: nach allen Versuchen gilt die Ecke, die vom Standort
	# aus am weitesten liegt. Von (100, 100) (links oben) ist das (910, 710).
	var config := BossMoverFixture.build_config()
	config.min_target_distance = 5000.0

	var next := BossMoverFixture.tick(
		_arrived_state(), 0.0, false, 1.0, null, BossMoverFixture.seeded(1), config
	)

	assert_eq(next.target, Vector2(BossMoverFixture.MAX_X, BossMoverFixture.MAX_Y))


func test_the_corner_is_the_one_opposite_to_where_the_boss_is() -> void:
	var config := BossMoverFixture.build_config()
	config.min_target_distance = 5000.0
	var expectations: Array[Array] = [
		[Vector2(900.0, 700.0), Vector2(90.0, 90.0)],
		[Vector2(900.0, 100.0), Vector2(90.0, 710.0)],
		[Vector2(100.0, 700.0), Vector2(910.0, 90.0)],
	]

	for expectation in expectations:
		var from: Vector2 = expectation[0]
		var corner: Vector2 = expectation[1]
		var next := BossMoverFixture.tick(
			BossMoverState.create_at(from),
			0.0,
			false,
			1.0,
			null,
			BossMoverFixture.seeded(1),
			config
		)

		assert_eq(next.target, corner, "von %s" % from)


func test_the_corner_is_chosen_by_the_middle_of_the_margin_rectangle() -> void:
	# Die Mitte des Rechtecks ist (500, 400): bei x = 499 gilt rechts, bei x = 501 links.
	var config := BossMoverFixture.build_config()
	config.min_target_distance = 5000.0

	var left_of_middle := BossMoverFixture.tick(
		BossMoverState.create_at(Vector2(499.0, 399.0)), 0.0, false, 1.0, null, null, config
	)
	var right_of_middle := BossMoverFixture.tick(
		BossMoverState.create_at(Vector2(501.0, 401.0)), 0.0, false, 1.0, null, null, config
	)

	assert_eq(left_of_middle.target, Vector2(BossMoverFixture.MAX_X, BossMoverFixture.MAX_Y))
	assert_eq(right_of_middle.target, Vector2(BossMoverFixture.MIN_X, BossMoverFixture.MIN_Y))


func test_exactly_in_the_middle_the_corner_is_the_upper_left_one() -> void:
	# Auf der Mitte (500, 400) gilt weder "links" noch "oben" (`<`), also die Ecke links oben.
	var config := BossMoverFixture.build_config()
	config.min_target_distance = 5000.0

	var next := BossMoverFixture.tick(
		BossMoverState.create_at(Vector2(500.0, 400.0)), 0.0, false, 1.0, null, null, config
	)

	assert_eq(next.target, Vector2(BossMoverFixture.MIN_X, BossMoverFixture.MIN_Y))


func test_all_attempts_are_used_before_the_corner() -> void:
	# 20 Versuche zu je zwei Würfen: 40 Würfe, dann liefert der Generator den 41. des Zwillings.
	var config := BossMoverFixture.build_config()
	config.min_target_distance = 5000.0
	var rng := BossMoverFixture.seeded(5)
	var twin := BossMoverFixture.seeded(5)
	for roll in 40:
		twin.randf()

	BossMoverFixture.tick(_arrived_state(), 0.0, false, 1.0, null, rng, config)

	assert_eq(rng.randf(), twin.randf())


func test_the_number_of_attempts_comes_from_the_config() -> void:
	var config := BossMoverFixture.build_config()
	config.min_target_distance = 5000.0
	config.max_target_attempts = 3
	var rng := BossMoverFixture.seeded(5)
	var twin := BossMoverFixture.seeded(5)
	for roll in 6:
		twin.randf()

	var next := BossMoverFixture.tick(_arrived_state(), 0.0, false, 1.0, null, rng, config)

	assert_eq(rng.randf(), twin.randf())
	assert_eq(next.target, Vector2(BossMoverFixture.MAX_X, BossMoverFixture.MAX_Y))
