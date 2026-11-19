extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.4): Die Warnung der Frostnova in der Szene
# des Deathknight. Echte Config der Szene, der Boss steht (Tempo 0,0001), kein Sturm, kein Griff;
# er beginnt in Phase 3 (60 Schaden, Schild aus). Nova 2 s nach Phase 3, Warnung 1,4 s, Alpha 0,4.

const DeathknightBossScene = preload("res://src/features/boss_arena/deathknight_boss.tscn")
const START: Vector2 = Vector2(900.0, 506.5)
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)


func _build_boss() -> DeathknightBoss:
	var boss := DeathknightBossScene.instantiate() as DeathknightBoss
	var config := boss.config.duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	var nova := config.frost_nova
	DeathknightFixture.make_still(config)
	config.frost_nova = nova
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	boss.config = config
	add_child_autofree(boss)
	boss.begin(START)
	boss.take_damage(60.0)
	return boss


func _view(boss: DeathknightBoss) -> FrostNovaView:
	return boss.get_node("NovaView") as FrostNovaView


func test_the_circle_shows_while_the_nova_warns() -> void:
	var boss := _build_boss()
	var player := CircleHitbox.create(START + Vector2(600.0, 0.0), 18.0)
	boss.advance(1999.0, player, ARENA_SIZE)
	assert_false(_view(boss).is_showing())

	boss.advance(1.0, player, ARENA_SIZE)
	boss.advance(700.0, player, ARENA_SIZE)

	assert_true(_view(boss).is_showing())
	assert_almost_eq(_view(boss).get_current_color().a, 0.4 * 0.5, 0.0001)

	boss.advance(700.0, player, ARENA_SIZE)
	assert_false(_view(boss).is_showing())


func test_the_boss_reports_no_dodge_problem_for_the_naked_character() -> void:
	var boss := _build_boss()
	var baseline := PlayerBaseline.create(400.0, 18.0, 250.0, 0.5, ARENA_SIZE)

	assert_eq(boss.find_feasibility_problems(baseline), [] as Array[String])
