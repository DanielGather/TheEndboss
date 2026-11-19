extends GutTest

# Neu, ohne Vorbild in TheIdle: Das Schild des Deathknight in der Szene. Eine zweite Leiste steht
# über der Lebensleiste und zeigt das Schild; Schaden nimmt erst das Schild, dann das Leben. Die
# Erneuerung (nach Zeit oder beim Leben, einstellbar) läuft mit `advance` und `take_damage`; die
# Leiste verschwindet mit dem Boss. Die Mechanik: tests/domain/combat/test_boss_shield*.gd.
#
# Zahlen: Schild 50, Leben 100, Start (900, 506,5); die Leisten sind 70 x 7 breit, die Lebensleiste
# 90 über der Körpermitte, die Schildleiste 100.

const DeathknightBossScene = preload("res://src/features/boss_arena/deathknight_boss.tscn")
const START: Vector2 = Vector2(900.0, 506.5)
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const FAR_PLAYER: CircleHitbox = null


func _config(
	mode: BossShieldConfig.RegenMode = BossShieldConfig.RegenMode.NONE
) -> DeathknightConfig:
	var config := load("res://src/config/deathknight_config.tres").duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	config.shield = config.shield.duplicate() as BossShieldConfig
	config.shield.regen_mode = mode
	config.shield.regen_hp_percent_thresholds = [50.0] as Array[float]
	return config


func _build_boss(config: DeathknightConfig = null) -> DeathknightBoss:
	var boss := DeathknightBossScene.instantiate() as DeathknightBoss
	boss.config = config if config != null else _config()
	add_child_autofree(boss)
	boss.begin(START)
	return boss


func _shield_bar(boss: DeathknightBoss) -> EntityHealthBar:
	return boss.get_node("%ShieldBar") as EntityHealthBar


func _health_bar(boss: DeathknightBoss) -> EntityHealthBar:
	return boss.get_node("%HealthBar") as EntityHealthBar


func _advance(boss: DeathknightBoss, delta_ms: float) -> void:
	boss.advance(delta_ms, CircleHitbox.create(Vector2(100.0, 900.0), 18.0), ARENA_SIZE)


func test_a_new_boss_shows_a_full_shield_bar_above_the_life_bar() -> void:
	var boss := _build_boss()

	assert_true(_shield_bar(boss).visible)
	assert_eq(_shield_bar(boss).get_fraction(), 1.0)
	assert_eq(boss.get_shield_fraction(), 1.0)
	assert_lt(
		_shield_bar(boss).get_bar_rect().position.y,
		_health_bar(boss).get_bar_rect().position.y,
		"weiter oben als die Lebensleiste"
	)
	assert_lte(
		_shield_bar(boss).get_bar_rect().end.y,
		_health_bar(boss).get_bar_rect().position.y,
		"ohne Überlappung"
	)


func test_both_bars_sit_on_the_body_center() -> void:
	var boss := _build_boss()

	assert_eq(_shield_bar(boss).position, START)
	assert_eq(_health_bar(boss).position, START)


func test_the_shield_bar_has_its_own_color() -> void:
	var boss := _build_boss()

	assert_ne(
		boss.config.shield_bar.fill_color,
		boss.config.health_bar.fill_color,
		"Schild und Leben lassen sich unterscheiden"
	)


func test_damage_lowers_the_shield_bar_first_and_leaves_the_life_bar() -> void:
	var boss := _build_boss()

	boss.take_damage(20.0)

	assert_eq(_shield_bar(boss).get_fraction(), 0.6)
	assert_eq(_health_bar(boss).get_fraction(), 1.0)
	assert_eq(boss.get_hp_fraction(), 1.0)


func test_the_rest_of_a_breaking_hit_lowers_the_life_bar() -> void:
	var boss := _build_boss()

	boss.take_damage(80.0)

	assert_eq(_shield_bar(boss).get_fraction(), 0.0)
	assert_eq(_health_bar(boss).get_fraction(), 0.7)


func test_a_broken_shield_leaves_the_empty_bar_by_default() -> void:
	var boss := _build_boss()

	boss.take_damage(50.0)

	assert_true(_shield_bar(boss).visible)
	assert_false(_shield_bar(boss).has_fill())


func test_the_bar_can_be_hidden_while_the_shield_is_broken() -> void:
	var config := _config()
	config.hides_shield_bar_when_broken = true
	var boss := _build_boss(config)
	boss.take_damage(30.0)
	assert_true(_shield_bar(boss).visible, "noch nicht zerstört")

	boss.take_damage(20.0)

	assert_false(_shield_bar(boss).visible)


func test_a_boss_without_a_shield_has_no_shield_bar() -> void:
	var config := _config()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	var boss := _build_boss(config)

	assert_false(_shield_bar(boss).visible)
	assert_eq(boss.get_shield_fraction(), 0.0)
	boss.take_damage(10.0)
	assert_eq(boss.get_hp_fraction(), 0.9)


func test_with_the_renewal_after_time_the_bar_fills_again() -> void:
	var boss := _build_boss(_config(BossShieldConfig.RegenMode.AFTER_TIME))
	boss.take_damage(50.0)

	_advance(boss, 9999.0)
	assert_eq(_shield_bar(boss).get_fraction(), 0.0)
	_advance(boss, 1.0)

	assert_eq(_shield_bar(boss).get_fraction(), 1.0)
	assert_eq(boss.get_shield_fraction(), 1.0)


func test_with_the_renewal_at_the_life_the_bar_fills_when_the_life_reaches_the_threshold() -> void:
	var boss := _build_boss(_config(BossShieldConfig.RegenMode.AT_HP_PERCENT))

	boss.take_damage(99.0)
	assert_eq(_shield_bar(boss).get_fraction(), 0.0)
	boss.take_damage(1.0)

	assert_eq(boss.get_hp_fraction(), 0.5)
	assert_eq(_shield_bar(boss).get_fraction(), 1.0)


func test_without_a_renewal_time_does_not_bring_the_shield_back() -> void:
	var boss := _build_boss()
	boss.take_damage(50.0)

	_advance(boss, 1000000.0)

	assert_eq(boss.get_shield_fraction(), 0.0)


func test_advancing_before_the_start_does_nothing() -> void:
	var boss := DeathknightBossScene.instantiate() as DeathknightBoss
	add_child_autofree(boss)

	assert_eq(boss.advance(1000.0, CircleHitbox.create(Vector2.ZERO, 1.0), ARENA_SIZE), 0.0)


func test_a_defeated_boss_hides_both_bars_and_they_stay_hidden() -> void:
	var boss := _build_boss()

	boss.take_damage(150.0)
	boss.heal_on_player_miss(1)
	boss.take_damage(10.0)

	assert_true(boss.is_defeated())
	assert_false(_shield_bar(boss).visible)
	assert_false(_health_bar(boss).visible)
