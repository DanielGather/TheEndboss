extends GutTest

# Neu, ohne Vorbild in TheIdle: Das Schild des Deathknight im Zustand des Boss. Schaden trifft erst
# das Schild, was darüber hinausgeht, das Leben; die Erneuerung (nach Zeit oder beim Leben) läuft
# über `advance` und `take_damage`. Die Mechanik allein: test_boss_shield.gd und
# test_boss_shield_regen.gd. Zahlen: 100 Leben, Schild 50, Zeit 10 000 ms, Schwelle 50 %.

const START: Vector2 = Vector2(900.0, 506.5)


func _boss(
	mode: BossShieldConfig.RegenMode = BossShieldConfig.RegenMode.NONE,
	overflow_to_life: bool = true
) -> DeathknightState:
	var config := DeathknightFixture.still_config()
	config.max_hp = 100.0
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 50.0
	config.shield.start_shield = 50.0
	config.shield.overflow_to_life = overflow_to_life
	config.shield.regen_mode = mode
	config.shield.regen_delay_ms = 10000.0
	config.shield.regen_hp_percent_thresholds = [50.0] as Array[float]
	config.area_cast = AreaCastConfig.new()
	return DeathknightState.create(config, START)


func test_a_new_boss_starts_with_a_full_shield_and_full_life() -> void:
	var boss := _boss()

	assert_eq(boss.get_shield().get_value(), 50.0)
	assert_eq(boss.get_hp(), 100.0)


func test_damage_takes_the_shield_before_the_life() -> void:
	var boss := _boss()

	boss.take_damage(30.0)

	assert_eq(boss.get_shield().get_value(), 20.0)
	assert_eq(boss.get_hp(), 100.0)


func test_the_rest_of_a_breaking_hit_lowers_the_life() -> void:
	var boss := _boss()

	boss.take_damage(80.0)

	assert_true(boss.get_shield().is_broken())
	assert_eq(boss.get_hp(), 70.0)


func test_without_overflow_a_breaking_hit_costs_no_life() -> void:
	var boss := _boss(BossShieldConfig.RegenMode.NONE, false)

	boss.take_damage(80.0)

	assert_true(boss.get_shield().is_broken())
	assert_eq(boss.get_hp(), 100.0)


func test_with_a_broken_shield_all_damage_hits_the_life() -> void:
	var boss := _boss()
	boss.take_damage(50.0)

	boss.take_damage(10.0)

	assert_eq(boss.get_hp(), 90.0)


func test_the_boss_is_defeated_only_when_shield_and_life_are_gone() -> void:
	var boss := _boss()

	boss.take_damage(149.0)
	assert_false(boss.is_defeated(), "1 Leben übrig")
	boss.take_damage(1.0)

	assert_true(boss.is_defeated())


func test_a_miss_heals_the_life_not_the_shield() -> void:
	var boss := _boss()
	boss.take_damage(70.0)

	boss.heal_on_player_miss(1)

	assert_eq(boss.get_hp(), 82.0, "80 + 2 % von 100")
	assert_eq(boss.get_shield().get_value(), 0.0)


func test_time_brings_the_shield_back_after_the_delay() -> void:
	var boss := _boss(BossShieldConfig.RegenMode.AFTER_TIME)
	boss.take_damage(50.0)

	DeathknightFixture.advance(boss, 9999.0)
	assert_true(boss.get_shield().is_broken())
	DeathknightFixture.advance(boss, 1.0)

	assert_eq(boss.get_shield().get_value(), 50.0)


func test_the_life_threshold_brings_the_shield_back_with_the_hit_that_reaches_it() -> void:
	var boss := _boss(BossShieldConfig.RegenMode.AT_HP_PERCENT)
	boss.take_damage(50.0)

	boss.take_damage(49.0)
	assert_true(boss.get_shield().is_broken(), "51 Leben: noch über 50 %")
	boss.take_damage(1.0)

	assert_eq(boss.get_hp(), 50.0)
	assert_eq(boss.get_shield().get_value(), 50.0)


func test_the_renewed_shield_takes_the_next_hits() -> void:
	var boss := _boss(BossShieldConfig.RegenMode.AT_HP_PERCENT)
	boss.take_damage(100.0)
	assert_eq(boss.get_shield().get_value(), 50.0, "bei 50 Leben erneuert")

	boss.take_damage(20.0)

	assert_eq(boss.get_hp(), 50.0, "das neue Schild hat es aufgenommen")
	assert_eq(boss.get_shield().get_value(), 30.0)


func test_a_defeated_boss_neither_takes_damage_nor_renews_the_shield() -> void:
	var boss := _boss(BossShieldConfig.RegenMode.AT_HP_PERCENT)
	boss.take_damage(500.0)

	boss.take_damage(10.0)
	DeathknightFixture.advance(boss, 100000.0)

	assert_true(boss.is_defeated())
	assert_eq(boss.get_hp(), 0.0)
	assert_eq(boss.get_shield().get_value(), 0.0, "das tödliche Leben löst keine Erneuerung aus")


func test_without_a_shield_the_boss_behaves_like_before() -> void:
	var config := DeathknightFixture.still_config()
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	config.area_cast = AreaCastConfig.new()
	var boss := DeathknightState.create(config, START)

	boss.take_damage(30.0)

	assert_eq(boss.get_hp(), 70.0)
	assert_false(boss.get_shield().has_shield())
