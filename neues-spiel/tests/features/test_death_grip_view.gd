extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.3, neu nach Daniels Probelauf): Der
# Todesgriff in der Szene des Deathknight: Ziellinie, Kette mit Glied (ein Ziel des Feuerballs)
# und die Bewegungsgrenze der Figur. Echte Config der Szene, der Boss steht (Tempo 0,0001), kein
# Sturm; er beginnt in Phase 2 (30 Schaden, Schild aus). Glied 40 Leben.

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


func test_the_grip_shows_aim_then_the_chain_with_its_link() -> void:
	var boss := _build_boss()
	var player := CircleHitbox.create(START + Vector2(400.0, 0.0), 18.0)
	boss.advance(16.0, player, ARENA_SIZE)
	assert_eq(_view(boss).get_look(), DeathGripView.Look.NONE)

	boss.advance(3000.0, player, ARENA_SIZE)
	assert_eq(_view(boss).get_look(), DeathGripView.Look.AIM)
	assert_null(boss.get_player_constraint())

	boss.advance(800.0, player, ARENA_SIZE)

	assert_eq(_view(boss).get_look(), DeathGripView.Look.CHAIN)
	assert_eq(boss.get_player_constraint().center, player.center)
	var targets := boss.get_targets()
	assert_eq(targets.size(), 2)
	assert_eq(targets[1].kind, CombatTarget.Kind.CHAIN)
	assert_almost_eq(_view(boss).get_link_color().a, 1.0, 0.0001)


func test_a_hit_on_the_link_fades_it_and_destroying_it_frees_the_player() -> void:
	var boss := _build_boss()
	var player := CircleHitbox.create(START + Vector2(400.0, 0.0), 18.0)
	boss.advance(16.0, player, ARENA_SIZE)
	boss.advance(3000.0, player, ARENA_SIZE)
	boss.advance(800.0, player, ARENA_SIZE)
	var link_id := boss.get_targets()[1].target_id

	boss.take_damage_on(link_id, 20.0)
	boss.advance(16.0, player, ARENA_SIZE)
	assert_almost_eq(_view(boss).get_link_color().a, 0.5, 0.0001, "halbes Leben")
	assert_eq(boss.get_hp_fraction(), 0.7, "der Boss bleibt unberührt")

	boss.take_damage_on(link_id, 20.0)
	boss.advance(16.0, player, ARENA_SIZE)

	assert_eq(_view(boss).get_look(), DeathGripView.Look.NONE)
	assert_null(boss.get_player_constraint())


func test_the_grip_lies_below_the_body() -> void:
	var boss := _build_boss()

	assert_lt(_view(boss).get_index(), boss.get_body().get_index())
