extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.1, Etappe 5): `TargetKindDamageRule` (Großwild,
# Schwarmbrecher) gibt mehr Schaden gegen eine Art von Ziel; mehrere Regeln zählen zusammen, auch
# mit den anderen Schadens-Regeln. `ConditionBoostRule.shock_duration_bonus_percent` (Gewitter)
# verlängert den Schock in Prozent, vor den Millisekunden von Dauerstrom.

const TOLERANCE: float = 0.0001
const NORMAL: TargetKindDamageRule.TargetKind = TargetKindDamageRule.TargetKind.NORMAL
const ELITE: TargetKindDamageRule.TargetKind = TargetKindDamageRule.TargetKind.ELITE
const BOSS: TargetKindDamageRule.TargetKind = TargetKindDamageRule.TargetKind.BOSS


func _rule(normal: float, elite: float, boss: float) -> TargetKindDamageRule:
	var rule := TargetKindDamageRule.new()
	rule.normal_damage_percent = normal
	rule.elite_damage_percent = elite
	rule.boss_damage_percent = boss
	return rule


func test_the_rule_validates_itself() -> void:
	assert_eq(_rule(1.0, 0.0, 0.0).validate(), [] as Array[String])
	assert_eq(_rule(0.0, 0.0, 0.0).validate().size(), 1, "gibt nichts")
	assert_eq(_rule(-1.0, 1.0, 0.0).validate().size(), 1, "kein Abzug")


func test_each_kind_of_target_gets_its_own_bonus() -> void:
	var rules := CharacterRules.create([_rule(2.0, 3.0, 4.0)] as Array[PassiveRuleDef])

	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, NORMAL), 1.02, TOLERANCE)
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, ELITE), 1.03, TOLERANCE)
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, BOSS), 1.04, TOLERANCE)
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false), 1.02, TOLERANCE, "ohne Art: normal")


func test_several_rules_add_up_with_the_other_damage_rules() -> void:
	var accelerant := BurningTargetDamageRule.new()
	accelerant.damage_percent = 10.0
	var rules := CharacterRules.create(
		[_rule(0.0, 1.0, 1.0), _rule(0.0, 6.0, 6.0), accelerant] as Array[PassiveRuleDef]
	)

	assert_almost_eq(rules.get_hit_damage_factor(1.0, true, ELITE), 1.17, TOLERANCE, "1 + 6 + 10")
	assert_almost_eq(rules.get_hit_damage_factor(1.0, false, NORMAL), 1.0, TOLERANCE)


func test_without_rules_every_target_takes_the_same() -> void:
	var rules := CharacterRules.create_empty()

	for kind: TargetKindDamageRule.TargetKind in [NORMAL, ELITE, BOSS]:
		assert_almost_eq(rules.get_hit_damage_factor(1.0, false, kind), 1.0, TOLERANCE)


func test_a_percent_longer_shock_multiplies_the_duration_before_the_flat_bonus() -> void:
	var storm := ConditionBoostRule.new()
	storm.shock_duration_bonus_percent = 10.0
	var small_storm := ConditionBoostRule.new()
	small_storm.shock_duration_bonus_percent = 2.0
	var current := ConditionBoostRule.new()
	current.shock_duration_bonus_ms = 2000.0
	var rules := CharacterRules.create([storm, small_storm, current] as Array[PassiveRuleDef])
	var shock := StatusParams.new()
	shock.element = Element.Kind.LIGHTNING
	var burn := StatusParams.new()
	burn.element = Element.Kind.FIRE

	rules.boost_status(shock)
	rules.boost_status(burn)

	assert_almost_eq(shock.duration_factor, 1.12, TOLERANCE, "Prozente zählen zusammen")
	assert_almost_eq(shock.shock_bonus_ms, 2000.0, TOLERANCE)
	assert_almost_eq(burn.duration_factor, 1.0, TOLERANCE, "nur der Schock")


func test_a_condition_boost_with_only_a_shock_percent_is_valid() -> void:
	var storm := ConditionBoostRule.new()
	storm.shock_duration_bonus_percent = 2.0
	var negative := ConditionBoostRule.new()
	negative.shock_duration_bonus_percent = -2.0

	assert_eq(storm.validate(), [] as Array[String])
	assert_false(negative.validate().is_empty())
