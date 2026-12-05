extends GutTest

# Neu (PRD Berufungen und Passivbaum 4.2–4.4, Etappe 3): `CharacterRules` fasst die Regeln der Figur
# zusammen: Zustände (Brand länger, stärker, stapelnd; Schock länger, mehr Krit-Zuschlag), Schaden
# je Treffer nach Leben und Ziel (Brandbeschleuniger, Wundfieber, Schmerzrausch: +1 % je 2 %
# fehlendes Leben), Lebensraub (Zähne zeigen), Barriere (Gerinnung, Überfluss) und die Kernregeln.
# Leere Regeln ändern nichts.

const STATUS_CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const TOLERANCE: float = 0.0001


func _boost(field_name: String, amount: float) -> ConditionBoostRule:
	var rule := ConditionBoostRule.new()
	rule.set(field_name, amount)
	return rule


func _low_life(damage_percent: float, lifesteal_bonus_percent: float) -> LowLifeRule:
	var rule := LowLifeRule.new()
	rule.damage_percent = damage_percent
	rule.lifesteal_bonus_percent = lifesteal_bonus_percent
	return rule


func _burn() -> StatusParams:
	return StatusParams.create_burn(4000.0, 10.0, 500.0, 0.1, Color.RED)


func test_empty_rules_change_nothing() -> void:
	var rules := CharacterRules.create_empty()
	var burn := _burn()

	rules.boost_status(burn)

	assert_eq(
		[burn.duration_ms, burn.damage_per_s_percent, burn.burn_stacks], [4000.0, 10.0, false]
	)
	assert_eq(rules.get_hit_damage_factor(0.1, true), 1.0)
	assert_eq(rules.get_lifesteal_factor(0.1), 1.0)
	assert_eq(rules.get_barrier_recharge_factor(), 1.0)
	assert_eq(rules.get_overheal_barrier_ratio(), 0.0)
	assert_null(rules.get_death_explosion())
	assert_null(rules.get_shock_spread())
	assert_null(rules.get_thunder_strike())


func test_burn_rules_lengthen_strengthen_and_stack_the_burn() -> void:
	var rules := CharacterRules.create(
		(
			[
				_boost("burn_duration_bonus_ms", 1000.0),
				_boost("burn_damage_bonus_percent", 15.0),
				BurnStackRule.new()
			]
			as Array[PassiveRuleDef]
		)
	)
	var burn := _burn()

	rules.boost_status(burn)

	assert_eq(burn.duration_ms, 5000.0)
	assert_almost_eq(burn.damage_per_s_percent, 11.5, TOLERANCE)
	assert_true(burn.burn_stacks)


func test_shock_rules_lengthen_the_shock_and_raise_its_crit_bonus() -> void:
	var config := load(STATUS_CONFIG_PATH) as StatusEffectConfig
	var rules := CharacterRules.create(
		(
			[
				_boost("shock_duration_bonus_ms", 2000.0),
				_boost("shock_crit_damage_bonus_percent", 10.0)
			]
			as Array[PassiveRuleDef]
		)
	)
	var shock := StatusParams.create_shock(config, 25.0)

	rules.boost_status(shock)
	var enemy_shock := EnemyShock.new()
	enemy_shock.apply(shock)

	assert_eq(shock.shock_crit_damage_bonus_percent, 35.0)
	assert_eq(enemy_shock.remaining_ms, config.shock_duration_ms + 2000.0)
	assert_almost_eq(enemy_shock.get_crit_damage_factor(true), 1.35, TOLERANCE)


func test_damage_depends_on_life_and_burning_target() -> void:
	var burning := BurningTargetDamageRule.new()
	var pain := MissingLifeDamageRule.new()
	var rules := CharacterRules.create(
		[burning, _low_life(10.0, 0.0), pain] as Array[PassiveRuleDef]
	)

	assert_almost_eq(rules.get_hit_damage_factor(1.0, false), 1.0, TOLERANCE)
	assert_almost_eq(rules.get_hit_damage_factor(1.0, true), 1.1, TOLERANCE)
	assert_almost_eq(rules.get_hit_damage_factor(0.6, false), 1.2, TOLERANCE, "40 % fehlen: +20 %")
	assert_almost_eq(rules.get_hit_damage_factor(0.4, true), 1.5, TOLERANCE, "10 + 10 + 30")


func test_pain_frenzy_gives_one_percent_per_two_percent_missing_life() -> void:
	var rules := CharacterRules.create([MissingLifeDamageRule.new()] as Array[PassiveRuleDef])

	assert_almost_eq(rules.get_hit_damage_factor(0.1, false), 1.45, TOLERANCE)
	assert_almost_eq(rules.get_hit_damage_factor(0.0, false), 1.5, TOLERANCE)


func test_lifesteal_is_a_fifth_stronger_only_below_half_life() -> void:
	var rules := CharacterRules.create([_low_life(0.0, 20.0)] as Array[PassiveRuleDef])

	assert_eq(rules.get_lifesteal_factor(0.5), 1.0)
	assert_almost_eq(rules.get_lifesteal_factor(0.49), 1.2, TOLERANCE)
	assert_eq(rules.get_hit_damage_factor(0.1, false), 1.0, "ohne Schadenszuschlag")


func test_barrier_rules_and_core_rules_are_found() -> void:
	var explosion := BurningDeathExplosionRule.new()
	var spread := ShockSpreadRule.new()
	var strike := ThunderStrikeRule.new()
	var rules := CharacterRules.create(
		(
			[BarrierRechargeRule.new(), OverhealBarrierRule.new(), explosion, spread, strike]
			as Array[PassiveRuleDef]
		)
	)

	assert_almost_eq(rules.get_barrier_recharge_factor(), 1.2, TOLERANCE)
	assert_almost_eq(rules.get_overheal_barrier_ratio(), 0.3, TOLERANCE)
	assert_eq(rules.get_death_explosion(), explosion)
	assert_eq(rules.get_shock_spread(), spread)
	assert_eq(rules.get_thunder_strike(), strike)
