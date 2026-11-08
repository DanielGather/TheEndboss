extends GutTest

# Zur Wut des Warlock in der Referenz (`enrage` in warlock.gameplay.config.ts, TheIdle) gibt es
# keinen Test. Regel 8: die Werte (PRD Warlock-Mechaniken, Abschnitt 5; das Bewegungstempo 2,5
# stammt aus der Referenz) und jede Prüfung von `validate()`. Die Resource steht als Teil der
# `warlock_gameplay_config.tres`.

const GAMEPLAY_CONFIG_PATH: String = "res://src/config/warlock_gameplay_config.tres"


func _problems_of(config: WarlockPhasesConfig) -> String:
	return " ".join(config.validate())


func test_the_real_phases_have_the_values_of_the_prd() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig
	assert_not_null(gameplay, "%s lässt sich nicht laden" % GAMEPLAY_CONFIG_PATH)
	if gameplay == null:
		return

	var phases := gameplay.phases
	assert_eq(phases.phase2_hp_ratio, 0.6)
	assert_eq(phases.enrage_hp_ratio, 0.25)
	assert_eq(phases.enrage_cooldown_multiplier, 0.6)
	assert_eq(phases.enrage_cast_speed_multiplier, 1.3)
	assert_eq(phases.enrage_telegraph_multiplier, 1.0)
	assert_eq(phases.enrage_movement_speed_multiplier, 2.5)
	assert_eq(phases.enrage_tint, Color(1.0, 0.75, 0.75))
	assert_eq(phases.enrage_screen_shake_px, 4.0)


func test_the_real_phases_are_valid() -> void:
	var gameplay := load(GAMEPLAY_CONFIG_PATH) as WarlockGameplayConfig

	assert_eq(gameplay.phases.validate(), [] as Array[String])


func test_a_ratio_of_zero_below_zero_above_one_or_nan_is_rejected() -> void:
	for invalid_ratio: float in [0.0, -0.1, 1.1, NAN]:
		var phase_two := WarlockPhasesConfig.new()
		phase_two.phase2_hp_ratio = invalid_ratio
		var enrage := WarlockPhasesConfig.new()
		enrage.enrage_hp_ratio = invalid_ratio

		assert_string_contains(_problems_of(phase_two), "phase2_hp_ratio", "%s" % invalid_ratio)
		assert_string_contains(_problems_of(enrage), "enrage_hp_ratio", "%s" % invalid_ratio)


func test_an_enrage_that_does_not_come_after_phase_two_is_rejected() -> void:
	var equal := WarlockPhasesConfig.new()
	equal.enrage_hp_ratio = equal.phase2_hp_ratio
	var swapped := WarlockPhasesConfig.new()
	swapped.phase2_hp_ratio = 0.2
	swapped.enrage_hp_ratio = 0.7

	assert_string_contains(_problems_of(equal), "kleiner als phase2_hp_ratio")
	assert_string_contains(_problems_of(swapped), "kleiner als phase2_hp_ratio")


func test_a_factor_of_one_means_no_change_and_is_valid() -> void:
	var config := WarlockPhasesConfig.new()
	config.enrage_cooldown_multiplier = 1.0
	config.enrage_cast_speed_multiplier = 1.0
	config.enrage_telegraph_multiplier = 1.0
	config.enrage_movement_speed_multiplier = 1.0

	assert_eq(config.validate(), [] as Array[String])


func test_each_factor_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for factor_name: String in [
		"enrage_cooldown_multiplier",
		"enrage_cast_speed_multiplier",
		"enrage_telegraph_multiplier",
		"enrage_movement_speed_multiplier",
	]:
		for invalid_factor: float in [0.0, -1.0, NAN, INF]:
			var config := WarlockPhasesConfig.new()
			config.set(factor_name, invalid_factor)

			assert_string_contains(_problems_of(config), factor_name, "%s" % invalid_factor)


func test_the_shake_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for shake_name: String in ["enrage_screen_shake_px", "enrage_screen_shake_ms"]:
		for invalid_amount: float in [-1.0, NAN, INF]:
			var config := WarlockPhasesConfig.new()
			config.set(shake_name, invalid_amount)

			assert_string_contains(_problems_of(config), shake_name, "%s" % invalid_amount)

		var none := WarlockPhasesConfig.new()
		none.set(shake_name, 0.0)
		assert_eq(none.validate(), [] as Array[String], shake_name)
