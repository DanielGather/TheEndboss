extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 10.2 bis 10.4, Etappe A7): Die Regeln der Pfade,
# Schlüsselsteine und Pakte in der Summe der Effekte (`AbilityEffectTally`) und dort, wo sie
# wirken: Gewitterherz an der Kette, Kritischer Fokus am Schaden, Lebenspakt an der Heilung, Hüter
# an den Auren, Glutseele am Brand. Erwartungen aus den Werten der Effekte nachgerechnet.

const CHAIN_CONFIG: String = "res://src/config/dungeon/chain_lightning_config.tres"


func _tally(effects: Array[AbilityUpgradeEffect]) -> AbilityEffectTally:
	return AbilityEffectTally.from_effects(effects)


func _storm_heart(loss: float = 15.0, max_jumps: int = 40) -> StormHeartEffect:
	var effect := StormHeartEffect.new()
	effect.loss_percent = loss
	effect.max_jumps = max_jumps
	return effect


func _jump_growth(percent: float) -> CardJumpGrowthEffect:
	var effect := CardJumpGrowthEffect.new()
	effect.growth_percent = percent
	effect.first_hit_price_percent = 0.0
	return effect


func test_storm_heart_jumps_up_to_its_limit_and_loses_its_share_per_jump() -> void:
	var config := load(CHAIN_CONFIG) as ChainLightningConfig
	var shape := _tally([_storm_heart(15.0, 40)] as Array[AbilityUpgradeEffect]).chain_shape

	assert_eq(shape.get_jump_count(config), 40)
	assert_almost_eq(shape.get_jump_factor(config), 0.85, 0.0001)


func test_storm_heart_and_a_jump_growth_multiply() -> void:
	var config := load(CHAIN_CONFIG) as ChainLightningConfig
	var effects: Array[AbilityUpgradeEffect] = [_storm_heart(), _jump_growth(8.0)]
	var shape := _tally(effects).chain_shape

	assert_almost_eq(shape.get_jump_factor(config), 0.85 * 1.08, 0.0001)


func test_storm_heart_survives_the_talents_of_a_cast() -> void:
	var config := load(CHAIN_CONFIG) as ChainLightningConfig
	var shape := _tally([_storm_heart(15.0, 40)] as Array[AbilityUpgradeEffect]).chain_shape

	var shaped := shape.with_talents(ChainLightningTalents.new(), [] as Array[bool])

	assert_eq(shaped.get_jump_count(config), 40)
	assert_almost_eq(shaped.get_jump_factor(config), 0.85, 0.0001)


func test_storm_heart_does_not_cut_a_longer_chain() -> void:
	var config := load(CHAIN_CONFIG) as ChainLightningConfig
	var shape := _tally([_storm_heart(15.0, 1)] as Array[AbilityUpgradeEffect]).chain_shape

	assert_eq(
		shape.get_jump_count(config),
		maxi(1, config.jump_count),
		"die Grenze nimmt keine Sprünge weg"
	)


func test_crit_focus_turns_the_crit_chance_into_more_damage_outside_the_cap() -> void:
	var focus := CritFocusEffect.new()
	focus.points_per_crit_point = 3.0
	var tally := _tally([focus] as Array[AbilityUpgradeEffect])

	assert_eq(tally.get_crit_chance(0.5), 0.0, "keine Krits mehr")
	assert_almost_eq(tally.trade_shape.get_crit_focus_factor(0.5), 2.5, 0.0001)
	assert_almost_eq(tally.trade_shape.get_crit_focus_factor(0.0), 1.0, 0.0001)


func test_without_crit_focus_the_factor_is_one() -> void:
	var tally := _tally([] as Array[AbilityUpgradeEffect])

	assert_almost_eq(tally.trade_shape.get_crit_focus_factor(0.5), 1.0, 0.0001)


func test_crit_focus_loses_against_an_earlier_crit_rule() -> void:
	var cold := NoCritEffect.new()
	cold.damage_bonus_percent = 20.0
	var focus := CritFocusEffect.new()
	var tally := _tally([cold, focus] as Array[AbilityUpgradeEffect])

	assert_almost_eq(tally.trade_shape.get_crit_focus_factor(0.5), 1.0, 0.0001)


func test_the_life_pact_halves_the_healing() -> void:
	var price := HealingFactorEffect.new()
	price.factor = 0.5

	assert_almost_eq(_tally([price] as Array[AbilityUpgradeEffect]).healing_factor, 0.5, 0.0001)


func test_healing_with_a_factor_heals_less_but_rewards_stay() -> void:
	var vitals := PlayerVitals.create(100.0, null, CharacterRules.create_empty())
	vitals.hp = 10.0
	vitals.healing_factor = 0.5

	vitals.heal(20.0, PlayerVitals.SOURCE_REGEN)
	assert_almost_eq(vitals.hp, 20.0, 0.0001)

	vitals.heal(20.0, PlayerVitals.SOURCE_REWARD)
	assert_almost_eq(vitals.hp, 40.0, 0.0001)


func test_the_guardian_doubles_the_aura_only_while_standing_long_enough() -> void:
	var guardian := StandingAuraEffect.new()
	guardian.radius_factor = 2.0
	guardian.standing_ms = 250.0
	var tally := _tally([guardian] as Array[AbilityUpgradeEffect])

	assert_almost_eq(tally.get_standing_aura_factor(0.0), 1.0, 0.0001)
	assert_almost_eq(tally.get_standing_aura_factor(249.0), 1.0, 0.0001)
	assert_almost_eq(tally.get_standing_aura_factor(250.0), 2.0, 0.0001)


func test_the_ember_soul_makes_the_burn_stronger() -> void:
	var power := CardElementEffect.new()
	power.rule = CardElementEffect.Rule.BURN_POWER
	power.amount = 100.0
	var rules := _tally([power] as Array[AbilityUpgradeEffect]).card_element_rules

	assert_almost_eq(rules.burn_power_percent, 100.0, 0.0001)


func test_crit_focus_works_on_the_additional_abilities_too() -> void:
	var abilities := (
		(load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent).abilities
	)
	var character := AbilityCharacterStats.create(1.0, 0.5, 2.0, 0.0, 0.0, 1.0)
	var focus := CritFocusEffect.new()
	focus.points_per_crit_point = 3.0
	var with_focus: Array[AbilityUpgradeEffect] = [focus]

	var wave := FirewaveStats.compute(abilities.firewave, character)
	var focused_wave := FirewaveStats.compute(abilities.firewave, character, with_focus)
	var cloak := FlameCloakStats.compute(
		abilities.flame_cloak, character, [] as Array[AbilityUpgradeEffect]
	)
	var focused_cloak := FlameCloakStats.compute(abilities.flame_cloak, character, with_focus)

	assert_almost_eq(focused_wave.damage_per_pulse, wave.damage_per_pulse * 2.5, 0.0001)
	assert_eq(focused_wave.crit_chance, 0.0, "die Welle trifft nie mehr kritisch")
	assert_almost_eq(focused_cloak.damage_per_tick, cloak.damage_per_tick * 2.5, 0.0001)
	assert_eq(focused_cloak.crit_chance, 0.0)
	assert_eq(wave.crit_chance, 0.5, "ohne Fokus bleibt alles")


func test_the_ember_soul_never_weakens_a_stronger_ash_explosion() -> void:
	var card := CardElementEffect.new()
	card.rule = CardElementEffect.Rule.ASH_EXPLOSION
	card.amount = 150.0
	card.count = 10
	card.radius_px = 70.0
	var path := CardElementEffect.new()
	path.rule = CardElementEffect.Rule.ASH_EXPLOSION
	path.amount = 100.0
	path.count = 4
	path.radius_px = 60.0
	var rules := _tally([card, path] as Array[AbilityUpgradeEffect]).card_element_rules

	assert_eq(rules.ash_tick_count, 10)
	assert_almost_eq(rules.ash_percent, 150.0, 0.0001)
	assert_almost_eq(rules.ash_radius_px, 70.0, 0.0001)


func test_the_ember_soul_alone_explodes_with_its_own_ticks() -> void:
	var path := CardElementEffect.new()
	path.rule = CardElementEffect.Rule.ASH_EXPLOSION
	path.amount = 100.0
	path.count = 4
	path.radius_px = 60.0
	var rules := _tally([path] as Array[AbilityUpgradeEffect]).card_element_rules

	assert_eq(rules.ash_tick_count, 4)
	assert_almost_eq(rules.ash_percent, 100.0, 0.0001)


func test_the_chain_master_makes_every_jump_stronger_with_the_real_chain() -> void:
	var config := load(CHAIN_CONFIG) as ChainLightningConfig
	var shape := _tally([_jump_growth(8.0)] as Array[AbilityUpgradeEffect]).chain_shape

	assert_almost_eq(shape.get_jump_factor(config), 1.08, 0.0001, "stärker statt schwächer")
