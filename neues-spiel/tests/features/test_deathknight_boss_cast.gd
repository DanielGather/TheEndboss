extends GutTest

# Neu, ohne Vorbild in TheIdle: Der Flächenzauber des Deathknight in der Szene. Solange das Schild
# steht, läuft der Zauber: Eine Zauberleiste (über Schild- und Lebensleiste) füllt sich, die Arena
# färbt sich ein, und wenn er fertig ist, gibt `advance` den tödlichen Schaden zurück. Das Schild zu
# brechen unterbricht ihn (Leiste und Färbung gehen). Die Mechanik: test_area_cast.gd und
# test_deathknight_state_cast.gd.
#
# Zahlen: Zauber 10 000 ms (hier gesetzt), Schild 50, Leben 100, Start (900, 506,5).

const DeathknightBossScene = preload("res://src/features/boss_arena/deathknight_boss.tscn")
const START: Vector2 = Vector2(900.0, 506.5)
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const PLAYER: CircleHitbox = null


func _config(is_cast_enabled: bool = true) -> DeathknightConfig:
	var config := load("res://src/config/deathknight_config.tres").duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	config.area_cast = AreaCastConfig.new()
	config.area_cast.cast_duration_ms = 10000.0
	config.area_cast.is_enabled = is_cast_enabled
	return config


func _build_boss(config: DeathknightConfig = null) -> DeathknightBoss:
	var boss := DeathknightBossScene.instantiate() as DeathknightBoss
	boss.config = config if config != null else _config()
	add_child_autofree(boss)
	boss.begin(START)
	return boss


func _advance(boss: DeathknightBoss, delta_ms: float) -> float:
	return boss.advance(delta_ms, CircleHitbox.create(Vector2(100.0, 900.0), 18.0), ARENA_SIZE)


func _cast_bar(boss: DeathknightBoss) -> EntityHealthBar:
	return boss.get_node("%CastBar") as EntityHealthBar


func _telegraph(boss: DeathknightBoss) -> AreaTelegraph:
	return boss.get_node("%AreaTelegraph") as AreaTelegraph


func test_before_the_first_frame_nothing_is_cast() -> void:
	var boss := _build_boss()

	assert_false(_cast_bar(boss).visible)
	assert_eq(_telegraph(boss).get_progress(), 0.0)


func test_the_cast_begins_with_the_first_frame_and_shows_its_bar() -> void:
	var boss := _build_boss()

	_advance(boss, 16.0)

	assert_true(boss.get_state().get_area_cast().is_casting())
	assert_true(_cast_bar(boss).visible)


func test_the_cast_bar_stands_above_the_shield_bar_and_on_the_body_center() -> void:
	var boss := _build_boss()
	var shield_bar := boss.get_node("%ShieldBar") as EntityHealthBar

	assert_eq(_cast_bar(boss).position, START)
	assert_lt(_cast_bar(boss).get_bar_rect().position.y, shield_bar.get_bar_rect().position.y)
	assert_lte(_cast_bar(boss).get_bar_rect().end.y, shield_bar.get_bar_rect().position.y)


func test_the_bar_and_the_tint_follow_the_progress() -> void:
	var boss := _build_boss()

	_advance(boss, 5000.0)

	assert_eq(_cast_bar(boss).get_fraction(), 0.5)
	assert_eq(_telegraph(boss).get_progress(), 0.5)
	assert_almost_eq(
		_telegraph(boss).get_current_color().a, boss.config.telegraph_color.a * 0.5, 0.0001
	)


func test_the_finished_cast_returns_lethal_damage_once() -> void:
	var boss := _build_boss()

	assert_eq(_advance(boss, 9999.0), 0.0)
	assert_eq(_advance(boss, 1.0), AreaCast.LETHAL_DAMAGE)
	assert_eq(_advance(boss, 1000.0), 0.0)
	assert_eq(_cast_bar(boss).get_fraction(), 1.0)
	assert_eq(_telegraph(boss).get_progress(), 1.0, "die ganze Arena ist eingefärbt")


func test_breaking_the_shield_removes_the_cast_bar_and_the_tint() -> void:
	var boss := _build_boss()
	_advance(boss, 6000.0)

	boss.take_damage(50.0)
	var damage := _advance(boss, 100000.0)

	assert_eq(damage, 0.0, "der Zauber ist unterbrochen")
	assert_false(_cast_bar(boss).visible)
	assert_eq(_telegraph(boss).get_progress(), 0.0)


func test_the_renewed_shield_starts_a_new_cast() -> void:
	var boss := _build_boss()
	_advance(boss, 6000.0)

	boss.take_damage(100.0)
	_advance(boss, 1000.0)

	assert_eq(boss.get_shield_fraction(), 1.0, "bei 50 Leben erneuert")
	assert_eq(_cast_bar(boss).get_fraction(), 0.1, "von vorn")
	assert_true(_cast_bar(boss).visible)


func test_without_the_cast_the_shield_is_just_a_shield() -> void:
	var boss := _build_boss(_config(false))

	var damage := _advance(boss, 1000000.0)

	assert_eq(damage, 0.0)
	assert_false(_cast_bar(boss).visible)
	assert_eq(_telegraph(boss).get_progress(), 0.0)


func test_a_defeated_boss_hides_the_cast_and_the_tint() -> void:
	var boss := _build_boss()
	_advance(boss, 5000.0)

	boss.take_damage(1000.0)

	assert_false(_cast_bar(boss).visible)
	assert_false(_telegraph(boss).visible)
	assert_eq(_advance(boss, 100000.0), 0.0)


func test_the_tint_lies_under_the_body() -> void:
	var boss := _build_boss()

	assert_lt(_telegraph(boss).get_index(), boss.get_body().get_index())
