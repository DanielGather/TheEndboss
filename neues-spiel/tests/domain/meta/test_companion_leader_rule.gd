extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.9, Etappe 7): Schlüsselknoten Herdenführer
# (`CompanionLeaderRule`). Treffer der Begleiter machen doppelten Schaden, alle anderen Treffer 70 %
# weniger. Der Faktor kommt nach den anderen Schadens-Regeln (mal, nicht dazu), ohne Herdenführer
# ändert die Frage „Begleiter?“ nichts. Werte aus der echten `passive_tree.tres`.

const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
const TOLERANCE: float = 0.0001

var _tree: PassiveTreeConfig


func before_all() -> void:
	_tree = load(TREE_PATH) as PassiveTreeConfig


func _keystone_rule(keystone_id: StringName) -> PassiveRuleDef:
	for keystone in _tree.keystones:
		if keystone.id == keystone_id:
			return keystone.bonus.rules[0]
	return null


func _leader() -> CompanionLeaderRule:
	return _keystone_rule(&"herdenfuehrer") as CompanionLeaderRule


func test_the_keystone_has_the_values_of_the_prd() -> void:
	var rule := _leader()

	assert_not_null(rule)
	assert_eq([rule.companion_damage_percent, rule.other_damage_reduction_percent], [100.0, 70.0])
	assert_eq(rule.validate(), [] as Array[String])
	assert_almost_eq(rule.get_damage_factor(true), 2.0, TOLERANCE)
	assert_almost_eq(rule.get_damage_factor(false), 0.3, TOLERANCE)


func test_a_reduction_of_100_percent_or_more_is_invalid() -> void:
	var rule := CompanionLeaderRule.new()
	rule.other_damage_reduction_percent = 100.0
	assert_false(rule.validate().is_empty(), "100 % weniger wäre kein Schaden")
	rule.other_damage_reduction_percent = -5.0
	assert_false(rule.validate().is_empty())
	rule.other_damage_reduction_percent = 70.0
	rule.companion_damage_percent = -1.0
	assert_false(rule.validate().is_empty())


func test_the_character_rules_double_companions_and_weaken_all_other_hits() -> void:
	var rules := CharacterRules.create([_leader()] as Array[PassiveRuleDef])
	var normal := TargetKindDamageRule.TargetKind.NORMAL

	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, normal, false, true), 2.0, TOLERANCE)
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, normal, false, false), 0.3, TOLERANCE)
	assert_almost_eq(
		rules.get_hit_damage_factor(1.0, false), 0.3, TOLERANCE, "ohne Angabe: kein Begleiter"
	)


func test_the_factor_multiplies_the_other_damage_rules() -> void:
	var abyss := _keystone_rule(&"am_abgrund") as LifeCapRule
	var rules := CharacterRules.create([abyss, _leader()] as Array[PassiveRuleDef])
	var normal := TargetKindDamageRule.TargetKind.NORMAL
	var base := 1.0 + abyss.damage_percent / 100.0

	assert_almost_eq(
		rules.get_hit_damage_factor(0.3, false, normal, false, true), base * 2.0, TOLERANCE
	)
	assert_almost_eq(
		rules.get_hit_damage_factor(0.3, false, normal, false, false), base * 0.3, TOLERANCE
	)


func test_without_the_keystone_companions_are_not_special() -> void:
	var rules := CharacterRules.create_empty()
	var normal := TargetKindDamageRule.TargetKind.NORMAL

	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, normal, false, true), 1.0, TOLERANCE)
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, normal, false, false), 1.0, TOLERANCE)


func test_only_the_first_leader_rule_counts() -> void:
	var stronger := CompanionLeaderRule.new()
	stronger.companion_damage_percent = 300.0
	var rules := CharacterRules.create([_leader(), stronger] as Array[PassiveRuleDef])

	assert_almost_eq(
		rules.get_hit_damage_factor(
			1.0, false, TargetKindDamageRule.TargetKind.NORMAL, false, true
		),
		2.0,
		TOLERANCE
	)
