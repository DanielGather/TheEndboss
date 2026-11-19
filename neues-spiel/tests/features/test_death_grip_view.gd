extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.3): Der Todesgriff in der Szene des
# Deathknight: Ziellinie, Kette, Fessel (mit der Bewegungsgrenze der Figur) und die Fläche des
# Todesstoßes. Echte Config der Szene, der Boss steht (Tempo 0,0001), kein Sturm; er beginnt in
# Phase 2 (30 Schaden, Schild aus).

const DeathknightBossScene = preload("res://src/features/boss_arena/deathknight_boss.tscn")
const START: Vector2 = Vector2(900.0, 506.5)
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)


func _build_boss() -> DeathknightBoss:
	var boss := DeathknightBossScene.instantiate() as DeathknightBoss
	var config := boss.config.duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	config.movement = BossMovementConfig.new()
	config.movement.speed = 0.0001
	config.charge = DeathknightChargeConfig.new()
	config.charge.enabled = false
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	boss.config = config
	add_child_autofree(boss)
	boss.begin(START)
	boss.take_damage(30.0)
	return boss


func _view(boss: DeathknightBoss) -> DeathGripView:
	return boss.get_node("GripView") as DeathGripView


func test_the_grip_shows_aim_chain_and_binding() -> void:
	var boss := _build_boss()
	var player := CircleHitbox.create(START + Vector2(400.0, 0.0), 18.0)
	boss.advance(16.0, player, ARENA_SIZE)
	assert_eq(_view(boss).get_look(), DeathGripView.Look.NONE)

	boss.advance(3000.0, player, ARENA_SIZE)
	assert_eq(_view(boss).get_look(), DeathGripView.Look.AIM)

	boss.advance(800.0, player, ARENA_SIZE)
	assert_eq(_view(boss).get_look(), DeathGripView.Look.CHAIN)
	assert_null(boss.get_player_constraint())

	boss.advance(500.0, player, ARENA_SIZE)
	assert_eq(_view(boss).get_look(), DeathGripView.Look.BOUND)
	assert_eq(boss.get_player_constraint().center, player.center)

	boss.advance(1000.0, player, ARENA_SIZE)
	assert_almost_eq(_view(boss).get_strike_color().a, 0.55 * 0.5, 0.0001, "halbe Fessel")


func test_a_player_who_blinked_away_sees_only_the_strike() -> void:
	var boss := _build_boss()
	var player := CircleHitbox.create(START + Vector2(400.0, 0.0), 18.0)
	boss.advance(16.0, player, ARENA_SIZE)
	boss.advance(3000.0, player, ARENA_SIZE)
	boss.advance(800.0, player, ARENA_SIZE)
	boss.advance(500.0, player, ARENA_SIZE)

	boss.advance(100.0, CircleHitbox.create(START + Vector2(400.0, 250.0), 18.0), ARENA_SIZE)

	assert_eq(_view(boss).get_look(), DeathGripView.Look.ESCAPED)
	assert_null(boss.get_player_constraint())


func test_the_grip_lies_below_the_body() -> void:
	var boss := _build_boss()

	assert_lt(_view(boss).get_index(), boss.get_body().get_index())
