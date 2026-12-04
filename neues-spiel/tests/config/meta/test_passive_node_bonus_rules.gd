extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.3, Etappe 1): Ein Knoten kann Regeln der Figur außerhalb von
# Fähigkeiten geben (`PassiveNodeBonus.rules`); sie prüfen sich mit dem Bonus.


func _bonus_with(rule: PassiveRuleDef) -> PassiveNodeBonus:
	var bonus := PassiveNodeBonus.new()
	bonus.description = "Eine Regel."
	bonus.rules = [rule] as Array[PassiveRuleDef]
	return bonus


func test_a_bonus_with_only_a_rule_gives_something_and_is_valid() -> void:
	var bonus := _bonus_with(CharacterRulesFixture.MarkerRule.new())

	assert_false(bonus.is_empty())
	assert_eq(bonus.validate(), [] as Array[String])


func test_a_bonus_with_a_rule_needs_a_description() -> void:
	var bonus := _bonus_with(CharacterRulesFixture.MarkerRule.new())
	bonus.description = ""

	assert_eq(bonus.validate().size(), 1)


func test_an_empty_rule_entry_is_a_problem() -> void:
	var bonus := _bonus_with(null)

	assert_true(bonus.validate().has("rules enthält einen leeren Eintrag."))


func test_the_problems_of_a_rule_are_reported() -> void:
	var rule := CharacterRulesFixture.MarkerRule.new()
	rule.problems = ["Wert fehlt."] as Array[String]

	assert_true(_bonus_with(rule).validate().has("rules: Wert fehlt."))


func test_the_base_rule_is_valid_by_itself() -> void:
	assert_eq(PassiveRuleDef.new().validate(), [] as Array[String])
