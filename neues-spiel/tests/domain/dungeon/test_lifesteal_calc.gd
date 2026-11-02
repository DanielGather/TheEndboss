extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 10.2 und 17.17): Lebensraub im Dungeon. Die Heilung eines Treffers
# ist Schaden mal Lebensraub mal Koeffizient der Fähigkeit, begrenzt vom Heilbudget, das mit der
# Zeit
# um einen Anteil des maximalen Lebens pro Sekunde wächst.

const TOLERANCE: float = 0.0001

var _rules: LifestealRules


func before_each() -> void:
	_rules = LifestealRules.new()


func test_the_heal_is_damage_times_lifesteal_times_the_coefficient() -> void:
	var result := LifestealCalc.heal_for_hit(100.0, 0.05, 0.3, 100.0)

	assert_almost_eq(result.heal, 1.5, TOLERANCE)
	assert_almost_eq(result.budget_left, 98.5, TOLERANCE)


func test_a_coefficient_of_zero_heals_nothing_and_keeps_the_budget() -> void:
	var result := LifestealCalc.heal_for_hit(100.0, 0.5, 0.0, 10.0)

	assert_eq(result.heal, 0.0)
	assert_eq(result.budget_left, 10.0)


func test_the_budget_limits_the_heal_and_is_reduced_only_by_the_actual_heal() -> void:
	var result := LifestealCalc.heal_for_hit(1000.0, 0.5, 1.0, 4.0)

	assert_almost_eq(result.heal, 4.0, TOLERANCE)
	assert_eq(result.budget_left, 0.0)


func test_an_empty_budget_heals_nothing() -> void:
	assert_eq(LifestealCalc.heal_for_hit(100.0, 0.5, 1.0, 0.0).heal, 0.0)


func test_negative_inputs_never_heal() -> void:
	assert_eq(LifestealCalc.heal_for_hit(-50.0, 0.5, 1.0, 10.0).heal, 0.0)
	assert_eq(LifestealCalc.heal_for_hit(50.0, -0.5, 1.0, 10.0).heal, 0.0)


func test_the_budget_starts_full_at_two_percent_of_the_maximum_life() -> void:
	var budget := LifestealBudget.new()

	budget.refill(16.0, 500.0, _rules)

	assert_almost_eq(budget.get_budget(), 10.0, TOLERANCE)


func test_the_budget_refills_with_time_but_holds_at_most_one_second() -> void:
	var budget := LifestealBudget.new()
	budget.refill(16.0, 500.0, _rules)
	budget.take_heal_for_hit(1000.0, 1.0, 1.0, _rules)
	assert_eq(budget.get_budget(), 0.0)

	budget.refill(500.0, 500.0, _rules)
	assert_almost_eq(budget.get_budget(), 5.0, TOLERANCE, "eine halbe Sekunde")
	budget.refill(5000.0, 500.0, _rules)

	assert_almost_eq(budget.get_budget(), 10.0, TOLERANCE, "nie mehr als eine Sekunde")


func test_lifesteal_heals_at_most_two_percent_of_the_maximum_life_per_second() -> void:
	var budget := LifestealBudget.new()
	var total_heal := 0.0

	for frame in 125:
		budget.refill(16.0, 500.0, _rules)
		total_heal += budget.take_heal_for_hit(10000.0, 1.0, 1.0, _rules)

	assert_almost_eq(
		total_heal, 29.84, 0.1, "2 Sekunden: der volle Vorrat (10) plus 124 Auffüllungen zu je 0,16"
	)


func test_with_the_rule_switched_off_nothing_heals() -> void:
	_rules.enabled = false
	var budget := LifestealBudget.new()
	budget.refill(16.0, 500.0, _rules)

	assert_eq(budget.take_heal_for_hit(100.0, 1.0, 1.0, _rules), 0.0)


func test_before_the_first_refill_nothing_heals() -> void:
	assert_eq(LifestealBudget.new().take_heal_for_hit(100.0, 1.0, 1.0, _rules), 0.0)


func test_the_real_rules_are_valid_with_two_percent() -> void:
	var real := load("res://src/config/dungeon/lifesteal_rules.tres") as LifestealRules

	assert_eq(real.validate(), [] as Array[String])
	assert_true(real.enabled)
	assert_eq(real.max_heal_per_sec_ratio, 0.02)
	_rules.max_heal_per_sec_ratio = 1.5
	assert_string_contains(" ".join(_rules.validate()), "max_heal_per_sec_ratio")


func test_hits_can_be_tagged_with_a_coefficient() -> void:
	var hits: Array[AbilityHit] = [AbilityHit.create("a", 5.0), AbilityHit.create("b", 5.0)]

	AbilityHit.tag_all(hits, 0.3)

	assert_eq(hits[0].lifesteal_coefficient, 0.3)
	assert_eq(AbilityHit.create("c", 1.0).lifesteal_coefficient, 1.0, "Standard: voll")
