extends GutTest

# PRD_Beute_Fortschrittskette 5: Regeln des Pech-Ausgleichs (Schlüssel, Garantie nach so vielen
# Fehlversuchen, im Spielstand oder nur im Lauf) und ihre Prüfung.


func test_the_rule_defaults() -> void:
	var rule := PityRuleDef.new()

	assert_eq(rule.key, "")
	assert_eq(rule.guarantee_after, 60)
	assert_true(rule.persistent)


func test_a_complete_rule_is_valid() -> void:
	assert_eq(LootFixture.rule("chest_gold", 25).validate(), [] as Array[String])


func test_a_rule_needs_a_key_and_at_least_one_miss() -> void:
	var problems := LootFixture.rule("", 0).validate()

	assert_eq(
		problems, ["key fehlt.", "guarantee_after muss mindestens 1 sein (ist 0)."] as Array[String]
	)


func test_problems_of_a_rule_carry_its_index() -> void:
	var config := LootFixture.rules([LootFixture.rule("chest_gold", 25), LootFixture.rule("", 6)])

	assert_eq(config.validate(), ["rules[1]: key fehlt."] as Array[String])


func test_a_missing_rule_is_a_problem() -> void:
	var config := LootFixture.rules([null] as Array[PityRuleDef])

	assert_eq(config.validate(), ["rules[0]: fehlt."] as Array[String])


func test_two_rules_with_the_same_key_are_a_problem() -> void:
	var config := LootFixture.rules(
		[LootFixture.rule("chest_gold", 25), LootFixture.rule("chest_gold", 10)]
	)

	assert_eq(config.validate(), ["rules[1]: key chest_gold gibt es schon."] as Array[String])


func test_find_rule_gives_the_rule_or_null() -> void:
	var gold := LootFixture.rule("chest_gold", 25)
	var config := LootFixture.rules([LootFixture.rule("crypt_iron_elite", 60), gold])

	assert_eq(config.find_rule("chest_gold"), gold)
	assert_null(config.find_rule("unknown"))
