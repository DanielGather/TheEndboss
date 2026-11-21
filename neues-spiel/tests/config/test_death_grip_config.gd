extends GutTest

# Neu, ohne Vorbild in TheIdle (Wunsch von Daniel vom 21.11.2026): Die Werte des Todesgriffs für
# den Schaden der hängenden Kette und die Fessel der Wut prüfen sich selbst (Regel 8).


func _has_problem_for(problems: Array[String], field: String) -> bool:
	for problem in problems:
		if problem.begins_with(field):
			return true
	return false


func test_the_default_config_is_valid() -> void:
	assert_eq(DeathGripConfig.new().validate(), [] as Array[String])


func test_the_number_of_chains_needs_at_least_one_and_a_max_not_below_the_min() -> void:
	var too_few := DeathGripConfig.new()
	too_few.root_min_chains = 0
	var crossed := DeathGripConfig.new()
	crossed.root_min_chains = 3
	crossed.root_max_chains = 2

	assert_has(
		too_few.validate(),
		"root_min_chains muss mindestens 1 und höchstens root_max_chains sein (ist 0, 3)."
	)
	assert_has(
		crossed.validate(),
		"root_min_chains muss mindestens 1 und höchstens root_max_chains sein (ist 3, 2)."
	)


func test_the_fetter_values_must_be_greater_than_zero() -> void:
	for field: String in [
		"damage_tick_s", "root_chain_length", "root_chain_hp", "root_charge_windup_s"
	]:
		var config := DeathGripConfig.new()
		config.set(field, 0.0)

		assert_true(_has_problem_for(config.validate(), field), field)


func test_the_damage_per_second_must_not_be_negative() -> void:
	var config := DeathGripConfig.new()
	config.damage_per_s = -1.0

	assert_true(_has_problem_for(config.validate(), "damage_per_s"))
