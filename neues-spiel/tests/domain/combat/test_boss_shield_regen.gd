extends GutTest

# Neu, ohne Vorbild in TheIdle: Wie das Schild eines Boss wiederkommt. Beide Arten sind vorbereitet
# und einzeln einstellbar (`regen_mode`): AFTER_TIME (feste Zeit nach der Zerstörung) und
# AT_HP_PERCENT (das Leben fällt auf oder unter eine Schwelle, jede Schwelle einmal); NONE lässt das
# Schild weg. Zahlen von Hand gerechnet: Schild 50, Zeit 10 000 ms, Schwellen 50 % (und 75 %).


func _shield(mode: BossShieldConfig.RegenMode, restore_fraction: float = 1.0) -> BossShield:
	var config := BossShieldConfig.new()
	config.max_shield = 50.0
	config.start_shield = 50.0
	config.regen_mode = mode
	config.regen_restore_fraction = restore_fraction
	config.regen_delay_ms = 10000.0
	config.regen_hp_percent_thresholds = [75.0, 50.0] as Array[float]
	return BossShield.create(config)


func _broken(shield: BossShield) -> BossShield:
	shield.absorb(50.0)
	return shield


# Nie


func test_without_renewal_a_broken_shield_stays_broken_over_time_and_life() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.NONE))

	shield.tick(1000000.0)
	shield.on_life_changed(0.01)

	assert_true(shield.is_broken())


# Nach fester Zeit


func test_after_the_delay_a_broken_shield_comes_back_full() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AFTER_TIME))

	shield.tick(9999.0)
	assert_true(shield.is_broken(), "eine Millisekunde zu früh")
	shield.tick(1.0)

	assert_eq(shield.get_value(), 50.0)
	assert_false(shield.is_broken())


func test_the_time_runs_over_several_frames() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AFTER_TIME))

	for frame in 624:
		shield.tick(16.0)
	assert_true(shield.is_broken(), "9984 ms")
	shield.tick(16.0)

	assert_false(shield.is_broken(), "10 000 ms")


func test_the_time_counts_from_the_destruction_not_before() -> void:
	var shield := _shield(BossShieldConfig.RegenMode.AFTER_TIME)

	shield.tick(60000.0)
	shield.absorb(50.0)
	shield.tick(9000.0)

	assert_true(shield.is_broken(), "die Zeit vor der Zerstörung zählt nicht")
	shield.tick(1000.0)
	assert_false(shield.is_broken())


func test_a_shield_that_is_not_broken_does_not_gain_from_time() -> void:
	var shield := _shield(BossShieldConfig.RegenMode.AFTER_TIME)
	shield.absorb(20.0)

	shield.tick(60000.0)

	assert_eq(shield.get_value(), 30.0, "Erneuert wird nur, was zerstört war")


func test_a_renewed_shield_can_be_broken_and_renewed_again() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AFTER_TIME))
	shield.tick(10000.0)

	shield.absorb(50.0)
	shield.tick(9999.0)
	assert_true(shield.is_broken())
	shield.tick(1.0)

	assert_eq(shield.get_value(), 50.0)


func test_the_restore_fraction_gives_back_only_a_part() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AFTER_TIME, 0.4))

	shield.tick(10000.0)

	assert_eq(shield.get_value(), 20.0, "40 % von 50")


func test_time_does_not_renew_in_the_hp_mode() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AT_HP_PERCENT))

	shield.tick(1000000.0)

	assert_true(shield.is_broken())


# Beim Leben


func test_the_shield_comes_back_when_the_life_falls_to_the_threshold() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AT_HP_PERCENT))

	shield.on_life_changed(0.76)
	assert_true(shield.is_broken(), "76 % ist noch über 75 %")
	shield.on_life_changed(0.75)

	assert_eq(shield.get_value(), 50.0, "genau auf der Schwelle zählt")


func test_a_threshold_works_once_per_fight() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AT_HP_PERCENT))
	shield.on_life_changed(0.7)
	shield.absorb(50.0)

	shield.on_life_changed(0.7)
	shield.on_life_changed(0.6)

	assert_true(shield.is_broken(), "die Schwelle 75 % hat schon gewirkt")


func test_each_threshold_works_for_itself() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AT_HP_PERCENT))
	shield.on_life_changed(0.7)
	shield.absorb(50.0)

	shield.on_life_changed(0.5)

	assert_eq(shield.get_value(), 50.0, "die zweite Schwelle (50 %)")


func test_jumping_over_two_thresholds_renews_the_shield_to_the_maximum_only() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AT_HP_PERCENT))

	shield.on_life_changed(0.1)

	assert_eq(shield.get_value(), 50.0, "zwei Schwellen auf einmal, nie über das größte")


func test_the_life_mode_gives_back_the_restore_fraction() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AT_HP_PERCENT, 0.5))

	shield.on_life_changed(0.75)

	assert_eq(shield.get_value(), 25.0)


func test_a_life_above_every_threshold_changes_nothing() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AT_HP_PERCENT))

	shield.on_life_changed(1.0)
	shield.on_life_changed(0.9)

	assert_true(shield.is_broken())


func test_the_life_does_not_renew_in_the_time_mode() -> void:
	var shield := _broken(_shield(BossShieldConfig.RegenMode.AFTER_TIME))

	shield.on_life_changed(0.01)

	assert_true(shield.is_broken())
