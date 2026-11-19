extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.1): Der Deathknight fährt auf die Figur zu,
# mit derselben Beschleunigung und denselben Rändern wie beim Wandern. Arena 1000 x 800, Tempo 100,
# Anfahrzeit 0,5 s: In 100 ms ändert sich die Geschwindigkeit um höchstens 20 (`BossMoverFixture`).


func _chase(
	state: BossMoverState, player: CircleHitbox, should_hold: bool = false
) -> BossMoverState:
	return BossMover.tick_toward_player(
		state,
		100.0,
		BossMoverFixture.ARENA_SIZE,
		BossMoverFixture.BOSS_RADIUS,
		player,
		BossMoverFixture.build_config(),
		1.0,
		should_hold
	)


func test_the_boss_speeds_up_toward_the_player() -> void:
	var player := CircleHitbox.create(Vector2(800.0, 400.0), 18.0)

	var state := _chase(BossMoverState.create_at(Vector2(200.0, 400.0)), player)

	assert_eq(state.velocity, Vector2(20.0, 0.0), "100 / 0,5 × 0,1 = 20")
	assert_almost_eq(state.position, Vector2(202.0, 400.0), Vector2(0.0001, 0.0001))
	assert_eq(state.mode, BossMoverState.Mode.CHASING)
	assert_eq(state.target, player.center)


func test_the_boss_turns_toward_a_player_who_moved() -> void:
	var moving := BossMoverState.create(
		Vector2(500.0, 400.0), Vector2(100.0, 0.0), BossMoverState.Mode.CHASING, Vector2.ZERO
	)
	var below := CircleHitbox.create(Vector2(500.0, 700.0), 18.0)

	var state := _chase(moving, below)

	assert_eq(state.velocity, Vector2(80.0, 20.0), "je Achse höchstens 20 näher an (0, 100)")


func test_holding_brakes_to_a_stop() -> void:
	var moving := BossMoverState.create(
		Vector2(500.0, 400.0), Vector2(30.0, 0.0), BossMoverState.Mode.CHASING, Vector2.ZERO
	)
	var player := CircleHitbox.create(Vector2(800.0, 400.0), 18.0)

	var state := _chase(_chase(moving, player, true), player, true)

	assert_eq(state.velocity, Vector2.ZERO)
	assert_eq(state.mode, BossMoverState.Mode.TELEGRAPHING)


func test_the_boss_stops_at_the_player_and_does_not_enter_him() -> void:
	var player := CircleHitbox.create(Vector2(500.0, 400.0), 18.0)
	var state := BossMoverState.create_at(Vector2(300.0, 400.0))

	for step in 60:
		state = _chase(state, player)

	assert_almost_eq(state.position.distance_to(player.center), 68.0, 0.0001, "Radius 50 + 18")
