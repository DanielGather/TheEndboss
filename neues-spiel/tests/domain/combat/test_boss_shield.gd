extends GutTest

# Neu, ohne Vorbild in TheIdle: das Schild eines Boss nimmt Schaden vor dem Leben auf. Zahlen von
# Hand gerechnet: Schild 50, Anfangswert 50, Überlauf an. Die Erneuerung (nach Zeit, beim Leben):
# test_boss_shield_regen.gd; mit Boss und Leben: test_deathknight_state_shield.gd.


func _config(max_shield: float = 50.0, overflow_to_life: bool = true) -> BossShieldConfig:
	var config := BossShieldConfig.new()
	config.max_shield = max_shield
	config.start_shield = max_shield
	config.overflow_to_life = overflow_to_life
	return config


func _shield(max_shield: float = 50.0, overflow_to_life: bool = true) -> BossShield:
	return BossShield.create(_config(max_shield, overflow_to_life))


func test_a_new_shield_starts_with_its_start_value() -> void:
	var config := _config()
	config.start_shield = 20.0

	var shield := BossShield.create(config)

	assert_eq(shield.get_value(), 20.0)
	assert_eq(shield.get_max_value(), 50.0)
	assert_eq(shield.get_fraction(), 0.4)
	assert_false(shield.is_broken())


func test_damage_below_the_shield_is_fully_absorbed() -> void:
	var shield := _shield()

	var damage_to_life := shield.absorb(30.0)

	assert_eq(damage_to_life, 0.0)
	assert_eq(shield.get_value(), 20.0)
	assert_eq(shield.get_fraction(), 0.4)


func test_damage_exactly_the_shield_breaks_it_without_overflow() -> void:
	var shield := _shield()

	var damage_to_life := shield.absorb(50.0)

	assert_eq(damage_to_life, 0.0)
	assert_eq(shield.get_value(), 0.0)
	assert_true(shield.is_broken())


func test_damage_above_the_shield_breaks_it_and_the_rest_hits_the_life() -> void:
	var shield := _shield()

	var damage_to_life := shield.absorb(80.0)

	assert_eq(damage_to_life, 30.0)
	assert_true(shield.is_broken())


func test_without_overflow_the_rest_of_the_breaking_hit_is_lost() -> void:
	var shield := _shield(50.0, false)

	var damage_to_life := shield.absorb(80.0)

	assert_eq(damage_to_life, 0.0)
	assert_true(shield.is_broken())


func test_damage_adds_up_over_several_hits() -> void:
	var shield := _shield()

	shield.absorb(20.0)
	shield.absorb(20.0)
	var damage_to_life := shield.absorb(20.0)

	assert_eq(shield.get_value(), 0.0)
	assert_eq(damage_to_life, 10.0, "30 verbraucht, 10 Rest")


func test_a_broken_shield_lets_all_damage_through_even_without_overflow() -> void:
	var shield := _shield(50.0, false)
	shield.absorb(50.0)

	var damage_to_life := shield.absorb(7.0)

	assert_eq(damage_to_life, 7.0)
	assert_eq(shield.get_value(), 0.0)


func test_no_damage_or_negative_damage_changes_nothing() -> void:
	var shield := _shield()

	assert_eq(shield.absorb(0.0), 0.0)
	assert_eq(shield.absorb(-5.0), 0.0)
	assert_eq(shield.get_value(), 50.0)


func test_a_boss_without_a_shield_lets_all_damage_through() -> void:
	var shield := _shield(0.0)

	var damage_to_life := shield.absorb(12.0)

	assert_false(shield.has_shield())
	assert_false(shield.is_broken(), "ohne Schild gibt es nichts, was zerstört wäre")
	assert_eq(shield.get_fraction(), 0.0)
	assert_eq(damage_to_life, 12.0)


func test_a_small_hit_lowers_the_shield_a_little() -> void:
	var shield := _shield()

	shield.absorb(0.5)

	assert_eq(shield.get_value(), 49.5)
	assert_lt(shield.get_fraction(), 1.0)


func test_the_break_count_counts_each_destruction_once() -> void:
	var shield := _shield()
	assert_eq(shield.get_break_count(), 0)

	shield.absorb(20.0)
	assert_eq(shield.get_break_count(), 0, "noch nicht zerstört")
	shield.absorb(30.0)
	assert_eq(shield.get_break_count(), 1)
	shield.absorb(10.0)

	assert_eq(shield.get_break_count(), 1, "ein leeres Schild geht nicht noch einmal kaputt")


# Damage-Meter (Etappe 4): was das Schild insgesamt geschluckt hat, auch über eine Erneuerung
# hinweg.
func test_the_absorbed_total_only_grows_and_survives_a_restore() -> void:
	var config := _config()
	config.regen_mode = BossShieldConfig.RegenMode.AT_HP_PERCENT
	config.regen_hp_percent_thresholds = [75.0]
	var shield := BossShield.create(config)

	shield.absorb(80.0)
	shield.on_life_changed(0.7)
	shield.absorb(10.0)

	assert_eq(shield.get_value(), 40.0, "voll wiedergekommen, dann 10 geschluckt")
	assert_eq(shield.get_absorbed_total(), 60.0, "50 + 10")
