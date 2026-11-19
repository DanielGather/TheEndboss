extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 2): Der Deathknight sagt jede neue Phase
# einmal an, „Die Kette“ bei 75 % und „Der Winter“ bei 50 % Leben. Der Boss steht still und greift
# nicht an, das Schild ist aus.

const DeathknightBossScene = preload("res://src/features/boss_arena/deathknight_boss.tscn")
const START: Vector2 = Vector2(900.0, 506.5)
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)

var _announcements: Array[String] = []


func _build_boss() -> DeathknightBoss:
	var boss := DeathknightBossScene.instantiate() as DeathknightBoss
	var config := boss.config.duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	DeathknightFixture.make_still(config)
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	boss.config = config
	add_child_autofree(boss)
	boss.begin(START)
	boss.announced.connect(func(text: String) -> void: _announcements.append(text))
	return boss


func _advance(boss: DeathknightBoss) -> void:
	boss.advance(16.0, DeathknightFixture.far_player(), ARENA_SIZE)


func before_each() -> void:
	_announcements.clear()


func test_each_new_phase_is_announced_once() -> void:
	var boss := _build_boss()
	_advance(boss)
	assert_eq(_announcements, [] as Array[String])

	boss.take_damage(30.0)
	_advance(boss)
	_advance(boss)
	assert_eq(_announcements, ["Die Kette"] as Array[String])

	boss.take_damage(30.0)
	_advance(boss)

	assert_eq(_announcements, ["Die Kette", "Der Winter"] as Array[String])


func test_a_skipped_phase_is_not_announced() -> void:
	var boss := _build_boss()

	boss.take_damage(60.0)
	_advance(boss)

	assert_eq(_announcements, ["Der Winter"] as Array[String])
