extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.2): Der Warnstreifen des Sturmangriffs
# liegt, solange der Sturm warnt, vom Boss bis ans Ende des Sturms, so breit wie der Boss, und
# wird mit der Warnung deckender. Mit der echten Config der Szene: erster Sturm nach 4 s, Warnung
# 1 s, Alpha 0,45; Boss-Radius 60.

const DeathknightBossScene = preload("res://src/features/boss_arena/deathknight_boss.tscn")
const START: Vector2 = Vector2(900.0, 506.5)
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)


func _build_boss() -> DeathknightBoss:
	var boss := DeathknightBossScene.instantiate() as DeathknightBoss
	var config := boss.config.duplicate() as DeathknightConfig
	config.movement = BossMovementConfig.new()
	config.movement.speed = 0.0001
	boss.config = config
	add_child_autofree(boss)
	boss.begin(START)
	return boss


func _view(boss: DeathknightBoss) -> DeathknightChargeView:
	return boss.get_node("ChargeView") as DeathknightChargeView


func test_the_stripe_shows_only_while_the_charge_warns() -> void:
	var boss := _build_boss()
	var player := CircleHitbox.create(START + Vector2(500.0, 0.0), 18.0)

	boss.advance(3900.0, player, ARENA_SIZE)
	assert_false(_view(boss).is_showing())

	boss.advance(100.0, player, ARENA_SIZE)
	boss.advance(500.0, player, ARENA_SIZE)

	assert_true(_view(boss).is_showing())
	var corners := _view(boss).get_corners()
	# Je 60 neben der Bahn; der Boss ist mit Tempo 0,0001 kaum vom Start weg.
	assert_almost_eq(corners[0], START + Vector2(0.0, -60.0), Vector2(0.01, 0.01))
	assert_almost_eq(corners[1], Vector2(1700.0, 446.5), Vector2(0.01, 0.01), "Rand bei 1700")
	assert_almost_eq(corners[2], Vector2(1700.0, 566.5), Vector2(0.01, 0.01))
	assert_almost_eq(_view(boss).get_current_color().a, 0.45 * 0.5, 0.0001, "halbe Warnung")

	boss.advance(500.0, player, ARENA_SIZE)
	assert_false(_view(boss).is_showing(), "im Sturm warnt nichts mehr")


func test_the_stripe_lies_below_the_body() -> void:
	var boss := _build_boss()

	assert_lt(_view(boss).get_index(), boss.get_body().get_index())
