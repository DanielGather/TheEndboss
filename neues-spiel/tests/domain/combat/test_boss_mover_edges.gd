extends GutTest

# Zu bossMover.ts (TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu, die Erwartung
# von Hand gerechnet. Arena 1000 x 800, Boss-Radius 50, Rand 40 (Mittelpunkt in x 90 bis 910, y 90
# bis 710), Tempo 100, Anfahrzeit 0,5 s (Änderung der Geschwindigkeit höchstens 20 je 100 ms).
# Hier: der Telegraph (Abbremsen vor dem Schuss), der Rand der Arena und die Figur als Hindernis.


func _telegraph(state: BossMoverState, delta_ms: float, multiplier: float = 1.0) -> BossMoverState:
	return BossMoverFixture.tick(state, delta_ms, true, multiplier)


func _player_at(point: Vector2, radius: float = 10.0) -> CircleHitbox:
	return CircleHitbox.create(point, radius)


# --- Telegraph ---


func test_a_telegraphing_boss_slows_down_by_the_limit_of_one_step() -> void:
	# Von (100, 0): in 100 ms um 20 auf (80, 0); Weg 80 * 0,1 = 8.
	var state := BossMoverFixture.telegraphing(Vector2(300.0, 300.0), Vector2(100.0, 0.0))

	var next := _telegraph(state, 100.0)

	assert_almost_eq(next.velocity.x, 80.0, 0.0001)
	assert_almost_eq(next.velocity.y, 0.0, 0.0001)
	assert_almost_eq(next.position.x, 308.0, 0.0001)
	assert_eq(next.mode, BossMoverState.Mode.TELEGRAPHING)


func test_a_telegraphing_boss_comes_to_a_stop_and_no_further() -> void:
	# 10 ist weniger als die Grenze 20: Die Geschwindigkeit wird 0 (nicht -10), der Boss bleibt
	# stehen.
	var state := BossMoverFixture.telegraphing(Vector2(300.0, 300.0), Vector2(10.0, -10.0))

	var next := _telegraph(state, 100.0)

	assert_eq(next.velocity, Vector2.ZERO)
	assert_eq(next.position, Vector2(300.0, 300.0))


func test_slowing_down_works_toward_zero_from_both_signs() -> void:
	var state := BossMoverFixture.telegraphing(Vector2(500.0, 400.0), Vector2(-100.0, -50.0))

	var next := _telegraph(state, 100.0)

	assert_almost_eq(next.velocity.x, -80.0, 0.0001)
	assert_almost_eq(next.velocity.y, -30.0, 0.0001)


func test_the_speed_factor_scales_the_slowing_down_too() -> void:
	# Faktor 2,5: Grenze 250 / 0,5 * 0,1 = 50 je 100 ms.
	var state := BossMoverFixture.telegraphing(Vector2(300.0, 300.0), Vector2(100.0, 0.0))

	var next := _telegraph(state, 100.0, 2.5)

	assert_almost_eq(next.velocity.x, 50.0, 0.0001)


func test_telegraphing_keeps_the_boss_from_picking_a_target() -> void:
	var rng := BossMoverFixture.seeded(1)
	var twin := BossMoverFixture.seeded(1)
	var state := BossMoverState.create_at(Vector2(300.0, 300.0))

	BossMoverFixture.tick(state, 100.0, true, 1.0, null, rng)

	assert_eq(rng.randf(), twin.randf(), "beim Telegraph wird nichts gewürfelt")


func test_a_boss_that_telegraphed_picks_a_new_target_afterward() -> void:
	# Nach dem Telegraph ist der Zustand nicht mehr "wandernd": Auch ein Ziel, das noch weit weg
	# liegt, wird verworfen und neu gewürfelt.
	var rng := BossMoverFixture.seeded(1)
	var twin := BossMoverFixture.seeded(1)
	var far_target := Vector2(800.0, 600.0)
	var telegraphed := BossMoverState.create(
		Vector2(300.0, 300.0), Vector2.ZERO, BossMoverState.Mode.TELEGRAPHING, far_target
	)

	var next := BossMoverFixture.tick(telegraphed, 100.0, false, 1.0, null, rng)

	assert_eq(next.mode, BossMoverState.Mode.WANDERING)
	assert_ne(next.target, far_target)
	assert_ne(rng.randf(), twin.randf(), "ein neues Ziel verbraucht Würfe")


func test_a_telegraph_keeps_the_last_target_in_the_state() -> void:
	var far_target := Vector2(800.0, 600.0)
	var driving := BossMoverFixture.wandering(
		Vector2(300.0, 300.0), Vector2(40.0, 40.0), far_target
	)

	var next := BossMoverFixture.tick(driving, 100.0, true)

	assert_eq(next.target, far_target)


func test_wandering_again_after_the_telegraph_starts_from_the_remaining_speed() -> void:
	var telegraphed := BossMoverFixture.telegraphing(Vector2(300.0, 300.0), Vector2(40.0, 0.0))

	var next := BossMoverFixture.tick(telegraphed, 0.0)

	assert_eq(next.velocity, Vector2(40.0, 0.0))


# --- Rand der Arena ---


func test_the_boss_is_held_at_each_edge_of_the_margin_rectangle() -> void:
	# Je Kante: Startpunkt knapp innen, Geschwindigkeit nach außen, Ziel in die Mitte (die
	# Geschwindigkeit sinkt nur um 20, der Schritt führt über den Rand hinaus und wird auf den Rand
	# begrenzt).
	var middle := Vector2(500.0, 400.0)
	var cases: Array[Array] = [
		[Vector2(92.0, 400.0), Vector2(-100.0, 0.0), Vector2(90.0, 400.0)],
		[Vector2(908.0, 400.0), Vector2(100.0, 0.0), Vector2(910.0, 400.0)],
		[Vector2(500.0, 92.0), Vector2(0.0, -100.0), Vector2(500.0, 90.0)],
		[Vector2(500.0, 708.0), Vector2(0.0, 100.0), Vector2(500.0, 710.0)],
	]

	for edge_case in cases:
		var state := BossMoverFixture.wandering(edge_case[0], edge_case[1], middle)

		var next := BossMoverFixture.tick(state, 100.0)

		assert_almost_eq(next.position.x, edge_case[2].x, 0.0001, "von %s" % edge_case[0])
		assert_almost_eq(next.position.y, edge_case[2].y, 0.0001, "von %s" % edge_case[0])


func test_a_boss_outside_the_margin_is_pulled_back_in() -> void:
	var state := BossMoverFixture.telegraphing(Vector2(20.0, 780.0), Vector2.ZERO)

	var next := _telegraph(state, 100.0)

	assert_eq(next.position, Vector2(BossMoverFixture.MIN_X, BossMoverFixture.MAX_Y))


func test_the_margin_follows_the_edge_margin_of_the_config() -> void:
	# Rand 100 + Radius 50 = 150: Der Mittelpunkt darf nicht links von 150 sein.
	var config := BossMoverFixture.build_config()
	config.edge_margin = 100.0
	var state := BossMoverFixture.telegraphing(Vector2(120.0, 400.0), Vector2.ZERO)

	var next := BossMoverFixture.tick(state, 100.0, true, 1.0, null, null, config)

	assert_eq(next.position.x, 150.0)


# --- Die Figur als Hindernis ---


func test_the_boss_is_pushed_out_of_the_player() -> void:
	# Boss (430, 300) fährt mit 100 nach rechts auf die Figur (480, 300, Radius 10) zu: Nach dem
	# Schritt wäre er bei 440, 40 entfernt; der Mindestabstand ist 50 + 10 = 60. Er wird auf 480 -
	# 60 = 420 zurückgeschoben.
	var state := BossMoverFixture.wandering(
		Vector2(430.0, 300.0), Vector2(100.0, 0.0), Vector2(900.0, 300.0)
	)

	var next := BossMoverFixture.tick(state, 100.0, false, 1.0, _player_at(Vector2(480.0, 300.0)))

	assert_almost_eq(next.position.x, 420.0, 0.0001)
	assert_almost_eq(next.position.y, 300.0, 0.0001)


func test_pushing_keeps_the_direction_from_the_player() -> void:
	# Figur (500, 400), Boss schräg darüber: (3, 4) entfernt = 5, schiebt auf Abstand 60 entlang
	# derselben Richtung: (500 + 36, 400 + 48).
	var state := BossMoverFixture.telegraphing(Vector2(503.0, 404.0), Vector2.ZERO)

	var next := BossMoverFixture.tick(state, 100.0, true, 1.0, _player_at(Vector2(500.0, 400.0)))

	assert_almost_eq(next.position.x, 536.0, 0.001)
	assert_almost_eq(next.position.y, 448.0, 0.001)


func test_an_boss_exactly_on_the_player_is_pushed_to_the_right() -> void:
	var state := BossMoverFixture.telegraphing(Vector2(480.0, 300.0), Vector2.ZERO)

	var next := BossMoverFixture.tick(state, 100.0, true, 1.0, _player_at(Vector2(480.0, 300.0)))

	assert_eq(next.position, Vector2(540.0, 300.0))


func test_a_boss_just_outside_the_minimum_distance_is_not_pushed() -> void:
	var state := BossMoverFixture.telegraphing(Vector2(541.0, 300.0), Vector2.ZERO)

	var next := BossMoverFixture.tick(state, 100.0, true, 1.0, _player_at(Vector2(480.0, 300.0)))

	assert_eq(next.position, Vector2(541.0, 300.0))


func test_a_boss_exactly_at_the_minimum_distance_is_not_pushed() -> void:
	var state := BossMoverFixture.telegraphing(Vector2(540.0, 300.0), Vector2.ZERO)

	var next := BossMoverFixture.tick(state, 100.0, true, 1.0, _player_at(Vector2(480.0, 300.0)))

	assert_eq(next.position, Vector2(540.0, 300.0))


func test_the_minimum_distance_adds_the_radius_of_the_player() -> void:
	# Radius der Figur 40: Mindestabstand 90; der Boss bei 540 (60 entfernt) wird auf 570 geschoben.
	var state := BossMoverFixture.telegraphing(Vector2(540.0, 300.0), Vector2.ZERO)

	var next := BossMoverFixture.tick(
		state, 100.0, true, 1.0, _player_at(Vector2(480.0, 300.0), 40.0)
	)

	assert_eq(next.position, Vector2(570.0, 300.0))


func test_a_push_into_the_wall_ends_on_the_margin() -> void:
	# Figur (900, 300), Boss (905, 300): Schieben ergäbe x = 960, der Rand begrenzt auf 910.
	var state := BossMoverFixture.telegraphing(Vector2(905.0, 300.0), Vector2.ZERO)

	var next := BossMoverFixture.tick(state, 100.0, true, 1.0, _player_at(Vector2(900.0, 300.0)))

	assert_eq(next.position, Vector2(BossMoverFixture.MAX_X, 300.0))


func test_the_player_is_never_moved() -> void:
	var player := _player_at(Vector2(480.0, 300.0))
	var state := BossMoverFixture.telegraphing(Vector2(485.0, 300.0), Vector2.ZERO)

	BossMoverFixture.tick(state, 100.0, true, 1.0, player)

	assert_eq(player.center, Vector2(480.0, 300.0))
	assert_eq(player.radius, 10.0)
