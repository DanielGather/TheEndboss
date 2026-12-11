extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 5, Etappe A2): Werte-Karten Ebene 2 und 3 und der
# Mehr-Topf. Die erwarteten Werte stehen im PRD (5.2 bis 5.4) und werden aus der Config gelesen.

const P: int = AbilityTag.Tag.PROJECTILE
const F: int = AbilityTag.Tag.FIRE
const L: int = AbilityTag.Tag.LIGHTNING
const C: int = AbilityTag.Tag.CHAIN

var _abilities: DungeonAbilitiesConfig = (
	load("res://src/config/dungeon/dungeon_abilities.tres") as DungeonAbilitiesConfig
)
var _texts: UpgradeStrengthTexts = UpgradeStrengthTexts.new()


func _effects_for(
	option_ids: Array[String], ability_id: DungeonAbility.Id, tags: int
) -> Array[AbilityUpgradeEffect]:
	return AbilityStats.select_applicable_upgrade_effects(
		ability_id, option_ids, _abilities.upgrades, tags
	)


func _tally(option_ids: Array[String], tags: int) -> AbilityEffectTally:
	return AbilityEffectTally.from_effects(
		_effects_for(option_ids, DungeonAbility.Id.FIREBALL, tags)
	)


func test_the_targeted_damage_cards_have_the_values_of_the_prd() -> void:
	var expected: Dictionary[String, int] = {
		"fire_power": F, "storm_power": L, "projectile_force": P, "chain_strength": C
	}
	for family in expected:
		var percents: Array[float] = []
		for suffix: String in ["", "_rare", "_epic", "_legendary"]:
			var option := _abilities.get_upgrade(family + suffix)
			var effect := option.effect as DamageBonusEffect
			percents.append(effect.percent)
			assert_eq(effect.affected_tags, expected[family], family)
			assert_eq(option.required_tags, expected[family], family)
			assert_eq(option.card_pool, AbilityUpgradeOption.CardPool.TARGETED)
		assert_eq(percents, [4.0, 10.0, 18.0, 35.0] as Array[float], family)


func test_fire_power_counts_only_for_fire_abilities() -> void:
	var picks: Array[String] = ["fire_power_epic", "glowing_power_epic"]

	# 9 % + 18 % im selben Topf: 1,27.
	assert_almost_eq(_tally(picks, P | F).get_damage_factor(), 1.27, 0.0001)
	# Ohne Feuer nur die allgemeine Karte.
	assert_almost_eq(_tally(picks, C | L).get_damage_factor(), 1.09, 0.0001)


func test_the_card_text_names_the_increased_pot() -> void:
	var effect := _abilities.get_upgrade("fire_power_rare").effect

	assert_eq(effect.describe_strength(_texts), "+10 % erhöhter Schaden")


func test_precise_projectiles_give_crit_only_to_projectiles() -> void:
	var picks: Array[String] = ["precise_projectiles_epic"]

	assert_almost_eq(_tally(picks, P | F).get_crit_chance(0.05), 0.21, 0.0001)
	assert_almost_eq(_tally(picks, C | L).get_crit_chance(0.05), 0.05, 0.0001)
	assert_eq(_tally(picks, P | F).crit_chance_bonus_percent, 0.0, "nicht für den ganzen Lauf")


func test_the_crit_cards_and_flight_wind_have_three_rarities() -> void:
	for family: String in ["precise_projectiles", "precise_chains", "flight_wind"]:
		assert_not_null(_abilities.get_upgrade(family + "_epic"), family)
		assert_null(_abilities.get_upgrade(family + "_legendary"), family)
	assert_eq(
		(_abilities.get_upgrade("flight_wind_epic").effect as ProjectileSpeedBonusEffect).percent,
		35.0
	)


func test_second_call_only_shortens_additional_abilities() -> void:
	var option := _abilities.get_upgrade("second_call")

	assert_false(option.applies_to(DungeonAbility.Id.FIREBALL))
	assert_false(option.applies_to(DungeonAbility.Id.CHAIN_LIGHTNING))
	assert_true(option.applies_to(DungeonAbility.Id.FIREWAVE))
	assert_eq(option.max_picks_per_run, 4)


func test_second_call_comes_only_with_an_additional_ability() -> void:
	var option := _abilities.get_upgrade("second_call")
	var state := RunUpgradeState.new()
	state.configure(_abilities.upgrades, _abilities.get_ability_tags())

	assert_false(UpgradeRoller.is_drawable(option, state, UpgradePoolConfig.new()))
	state.build.activate(DungeonAbility.Id.FIREWAVE)
	assert_true(UpgradeRoller.is_drawable(option, state, UpgradePoolConfig.new()))


func test_narrowing_costs_one_projectile_but_never_the_last() -> void:
	var tally := AbilityEffectTally.new()
	tally.projectile_count_reduction = 1
	assert_eq(AbilityStats.build_projectile_plans(tally).size(), 1, "einer bleibt")

	tally.add_additional_projectiles(2, 15.0, 1.0)
	assert_eq(AbilityStats.build_projectile_plans(tally).size(), 2, "3 Geschosse minus 1")


func test_narrowing_is_thirty_percent_more_and_needs_projectiles() -> void:
	var option := _abilities.get_upgrade("narrowing")
	var tally := _tally(["narrowing"] as Array[String], P | F)

	assert_almost_eq(tally.more_damage_factor, 1.3, 0.0001)
	assert_eq(tally.projectile_count_reduction, 1)
	assert_eq(
		option.required_stat_keys,
		(
			AbilityStatKey.Key.PROJECTILE_COUNT
			| AbilityStatKey.Key.COMPANION_COUNT
			| AbilityStatKey.Key.TRAP_COUNT
		),
		"seit Etappe B2 auch Begleiter und Fallen"
	)
	assert_eq(option.rarity, UpgradeRarity.Rarity.EPIC)


func test_glass_power_is_forty_percent_more_for_a_fifth_of_the_life() -> void:
	var tally := _tally(["glass_power"] as Array[String], P | F)

	assert_almost_eq(tally.more_damage_factor, 1.4, 0.0001)
	assert_almost_eq(tally.get_max_life_factor(), 0.8, 0.0001)
	assert_eq(_abilities.get_upgrade("glass_power").rarity, UpgradeRarity.Rarity.LEGENDARY)


func test_purity_rests_while_the_build_has_two_elements() -> void:
	var build := RunBuild.create(
		{DungeonAbility.Id.FIREBALL: P | F}, {}, DungeonAbility.Id.FIREBALL
	)
	var effects := _effects_for(["purity"] as Array[String], DungeonAbility.Id.FIREBALL, P | F)

	assert_eq(build.keep_fitting(effects).size(), 1)
	build.add_card_element(Element.Kind.LIGHTNING)
	assert_eq(build.keep_fitting(effects).size(), 0)
	assert_eq(_abilities.get_upgrade("purity").max_element_count, 1)


func test_purity_is_not_offered_with_two_elements() -> void:
	var option := _abilities.get_upgrade("purity")
	var state := RunUpgradeState.new()
	state.configure(_abilities.upgrades, _abilities.get_ability_tags())

	assert_true(UpgradeRoller.is_drawable(option, state, UpgradePoolConfig.new()))
	state.build.add_card_element(Element.Kind.FROST)
	assert_false(UpgradeRoller.is_drawable(option, state, UpgradePoolConfig.new()))


func test_the_conditional_cards_have_their_rules() -> void:
	var rules := (
		_tally(
			(
				[
					"smolder",
					"execution",
					"voltage_spike",
					"opening_strike",
					"spark_igniter",
					"life_spark"
				]
				as Array[String]
			),
			P | F
		)
		. card_hit_rules
	)

	assert_eq(rules.burning_damage_percent, 20.0)
	assert_eq(rules.low_life_damage_percent, 30.0)
	assert_almost_eq(rules.low_life_threshold, 0.3, 0.0001)
	assert_almost_eq(rules.shocked_crit_chance, 0.15, 0.0001)
	assert_true(rules.first_hit_crits)
	assert_eq(rules.crit_status_factor, 2.0)
	assert_eq(rules.crit_lifesteal_factor, 2.0)


func test_element_conditions_need_their_element() -> void:
	assert_eq(_abilities.get_upgrade("smolder").required_tags, F)
	assert_eq(_abilities.get_upgrade("voltage_spike").required_tags, L)
	assert_eq(_abilities.get_upgrade("spark_igniter").required_element_count, 1)


func test_the_price_texts_use_the_right_number() -> void:
	var texts := CardStrengthTexts.new()

	assert_string_contains(texts.describe_fewer_projectiles(1), "1 Geschoss, Begleiter, Falle")
	assert_string_contains(texts.describe_fewer_projectiles(2), "2 Geschosse, Begleiter, Fallen")
	assert_eq(texts.validate(), [] as Array[String])
