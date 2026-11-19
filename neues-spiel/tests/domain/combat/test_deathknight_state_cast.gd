extends GutTest

# Neu, ohne Vorbild in TheIdle: Schild und Flächenzauber zusammen. Solange das Schild des
# Deathknight steht, zaubert er; ist der Zauber fertig, ist der Schaden an der Figur tödlich. Das
# Schild zu brechen unterbricht ihn. Die Phase beginnt mit dem Schild: zu Beginn und bei jeder
# Erneuerung (hier bei 50 % und 25 % des Lebens, beliebig viele einstellbar). Zahlen von Hand
# gerechnet: Leben 100, Schild 50, Zauber 10 000 ms.

const START: Vector2 = Vector2(900.0, 506.5)


func _boss(thresholds: Array[float] = [50.0, 25.0]) -> DeathknightState:
	var config := DeathknightFixture.still_config()
	config.max_hp = 100.0
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 50.0
	config.shield.start_shield = 50.0
	config.shield.regen_mode = BossShieldConfig.RegenMode.AT_HP_PERCENT
	config.shield.regen_hp_percent_thresholds = thresholds
	config.area_cast = AreaCastConfig.new()
	config.area_cast.cast_duration_ms = 10000.0
	return DeathknightState.create(config, START)


func test_the_cast_begins_with_the_fight() -> void:
	var boss := _boss()

	var damage := DeathknightFixture.advance(boss, 16.0)

	assert_eq(damage, 0.0)
	assert_true(boss.get_area_cast().is_casting())


func test_a_finished_cast_deals_lethal_damage_whatever_the_life_of_the_player() -> void:
	var boss := _boss()

	var damage := DeathknightFixture.advance(boss, 10000.0)

	assert_eq(damage, AreaCast.LETHAL_DAMAGE)


func test_the_lethal_damage_is_dealt_once() -> void:
	var boss := _boss()
	DeathknightFixture.advance(boss, 10000.0)

	assert_eq(DeathknightFixture.advance(boss, 1000.0), 0.0)


func test_breaking_the_shield_in_time_stops_the_cast_for_good() -> void:
	var boss := _boss()
	DeathknightFixture.advance(boss, 9000.0)

	boss.take_damage(50.0)
	var damage := DeathknightFixture.advance(boss, 100000.0)

	assert_eq(damage, 0.0)
	assert_false(boss.get_area_cast().is_casting())
	assert_eq(boss.get_area_cast().get_state(), AreaCast.State.IDLE)


func test_the_cast_stops_in_the_same_frame_the_shield_is_broken() -> void:
	var boss := _boss()
	DeathknightFixture.advance(boss, 9999.0)
	boss.take_damage(50.0)

	assert_eq(
		DeathknightFixture.advance(boss, 1.0), 0.0, "die letzte Millisekunde trifft nicht mehr"
	)


func test_the_next_phase_begins_when_the_life_reaches_50_percent() -> void:
	var boss := _boss()
	DeathknightFixture.advance(boss, 100.0)
	boss.take_damage(50.0)
	DeathknightFixture.advance(boss, 100.0)
	assert_false(boss.get_area_cast().is_casting(), "Phase 1 vorbei")

	boss.take_damage(50.0)
	assert_eq(boss.get_shield().get_value(), 50.0, "bei 50 Leben erneuert")
	DeathknightFixture.advance(boss, 100.0)

	assert_true(boss.get_area_cast().is_casting(), "Phase 2 beginnt")
	assert_eq(boss.get_area_cast().get_progress(), 0.01)


func test_every_phase_has_the_full_time_again() -> void:
	var boss := _boss()
	DeathknightFixture.advance(boss, 9000.0)
	boss.take_damage(100.0)
	DeathknightFixture.advance(boss, 9000.0)

	assert_eq(DeathknightFixture.advance(boss, 900.0), 0.0, "9 900 ms der neuen Phase")
	assert_eq(
		DeathknightFixture.advance(boss, 100.0), AreaCast.LETHAL_DAMAGE, "10 000 ms der neuen Phase"
	)


func test_the_next_phase_begins_at_25_percent_too() -> void:
	var boss := _boss()
	boss.take_damage(100.0)
	assert_eq(boss.get_hp(), 50.0, "Schild 50 gebrochen, 50 Rest: Schwelle 50 %")
	assert_eq(boss.get_shield().get_value(), 50.0)

	boss.take_damage(75.0)

	assert_eq(boss.get_hp(), 25.0)
	assert_eq(boss.get_shield().get_value(), 50.0, "Schwelle 25 %")


func test_more_phases_are_just_more_thresholds() -> void:
	var boss := _boss([75.0, 50.0, 25.0])
	var expected_life := [75.0, 50.0, 25.0]

	for life: float in expected_life:
		boss.take_damage(75.0)
		assert_eq(boss.get_hp(), life)
		assert_eq(boss.get_shield().get_value(), 50.0, "Phase bei %s Leben" % life)


func test_a_hit_that_breaks_the_shield_and_renews_it_at_once_still_interrupts_the_cast() -> void:
	var boss := _boss()
	DeathknightFixture.advance(boss, 9000.0)

	boss.take_damage(100.0)

	assert_eq(boss.get_shield().get_value(), 50.0, "im selben Schlag erneuert")
	assert_eq(boss.get_area_cast().get_state(), AreaCast.State.IDLE, "der Zauber ist trotzdem weg")


func test_without_a_shield_there_is_no_cast() -> void:
	var config := DeathknightFixture.still_config()
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	config.area_cast = AreaCastConfig.new()
	var shieldless := DeathknightState.create(config, START)

	assert_eq(DeathknightFixture.advance(shieldless, 1000000.0), 0.0)
	assert_false(shieldless.get_area_cast().is_casting())


func test_a_disabled_cast_leaves_a_plain_shield() -> void:
	var config := DeathknightFixture.still_config()
	config.shield = BossShieldConfig.new()
	config.area_cast = AreaCastConfig.new()
	config.area_cast.is_enabled = false
	var boss := DeathknightState.create(config, START)

	assert_eq(DeathknightFixture.advance(boss, 1000000.0), 0.0)
	assert_false(boss.get_area_cast().is_casting())


func test_a_defeated_boss_does_not_cast() -> void:
	var boss := _boss()
	DeathknightFixture.advance(boss, 5000.0)
	boss.take_damage(1000.0)

	assert_eq(DeathknightFixture.advance(boss, 100000.0), 0.0)
