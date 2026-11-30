extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 9.5): Kein Runen-Aufbau darf im simulierten Dungeon-Lauf mehr als
# 25 % über dem Mittel aller sinnvollen Aufbauten liegen. Die Grenze steht in der
# `SimulationAssumptionsConfig`; `tools/measure_runes.gd -- … Aufbau` misst dagegen.

const ASSUMPTIONS_PATH: String = "res://src/config/balancing/simulation_assumptions.tres"


func test_the_limit_for_rune_builds_starts_at_a_quarter() -> void:
	var assumptions := load(ASSUMPTIONS_PATH) as SimulationAssumptionsConfig

	assert_eq(assumptions.rune_build_max_above_mean, 0.25)


func test_the_limit_must_not_be_negative() -> void:
	var assumptions := (load(ASSUMPTIONS_PATH) as SimulationAssumptionsConfig).duplicate()
	assumptions.rune_build_max_above_mean = -0.1

	assert_true(
		assumptions.validate().has("rune_build_max_above_mean muss mindestens 0 sein (ist -0.1).")
	)


func test_the_strongest_build_is_compared_with_the_mean_of_all() -> void:
	var assumptions := SimulationAssumptionsConfig.new()
	assumptions.rune_build_max_above_mean = 0.25

	# Mittel 2,0: 2,4 liegt 20 % darüber, 2,6 liegt 30 % darüber.
	assert_almost_eq(assumptions.get_build_spread([1.6, 2.0, 2.4]), 0.2, 0.0001)
	assert_true(assumptions.is_build_spread_allowed([1.6, 2.0, 2.4]))
	assert_false(assumptions.is_build_spread_allowed([1.4, 2.0, 2.6]))
	assert_eq(assumptions.get_build_spread([]), 0.0)
