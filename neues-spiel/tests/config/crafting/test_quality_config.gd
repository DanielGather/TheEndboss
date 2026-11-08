extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität, Abschnitt 3, Etappe 1): `QualityConfig` und
# `QualityTierDef`. Erwartet aus der Tabelle des PRDs, nicht aus dem Code: GOOD +5 % (25 % bis
# 30 %), FINE +10 % (10 % bis 15 %), MASTERWORK +20 % (3 % bis 5 %), ARTWORK +30 % (0,1 %), dazu
# 10 Level bis zur vollen Chance, Mitleid an bei 30 Herstellungen, Qualität nur beim Juwelier.

const CONFIG_DIRECTORY: String = "res://src/config/crafting"
const QUALITY_CONFIG_PATH: String = "res://src/config/crafting/quality_config.tres"
const TIER := ItemQuality.Tier

# Zeile: Stufe, Anzeige, Farbe, Bonus, Chance Start, Chance max.
const EXPECTED_TIERS: Array[Array] = [
	[TIER.NORMAL, "Normal", "c8c8c8", 0.0, 0.0, 0.0],
	[TIER.GOOD, "Gut", "5fd35f", 0.05, 0.25, 0.30],
	[TIER.FINE, "Erlesen", "4fa3ff", 0.10, 0.10, 0.15],
	[TIER.MASTERWORK, "Meisterwerk", "9b6bff", 0.20, 0.03, 0.05],
	[TIER.ARTWORK, "Kunstwerk", "ffc23d", 0.30, 0.001, 0.001],
]


func _valid_config() -> QualityConfig:
	return (load(QUALITY_CONFIG_PATH) as QualityConfig).duplicate(true) as QualityConfig


func test_all_quality_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, QualityConfig)

	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as QualityConfig).validate(), [] as Array[String], config.resource_path)


func test_the_tiers_have_the_values_of_the_prd() -> void:
	var config := load(QUALITY_CONFIG_PATH) as QualityConfig

	assert_eq(config.tiers.size(), 5)
	for expected: Array in EXPECTED_TIERS:
		var tier_def := config.get_tier_def(expected[0])
		assert_not_null(tier_def, str(expected[0]))
		if tier_def == null:
			continue
		assert_eq(tier_def.display_name, expected[1])
		assert_eq(tier_def.color, Color(expected[2]))
		assert_eq(tier_def.stat_bonus, expected[3])
		assert_eq(tier_def.chance_start, expected[4])
		assert_eq(tier_def.chance_max, expected[5])


func test_the_general_values_have_the_values_of_the_prd() -> void:
	var config := load(QUALITY_CONFIG_PATH) as QualityConfig
	var expected_skills: Array[Skills.SkillType] = [Skills.SkillType.JEWELCRAFTING]

	assert_eq(config.levels_to_max, 10)
	assert_true(config.pity_enabled)
	assert_eq(config.pity_threshold_masterwork, 30)
	assert_eq(config.quality_enabled_skills, expected_skills)


func test_the_enum_has_the_five_tiers_in_order() -> void:
	assert_eq(ItemQuality.Tier.keys(), ["NORMAL", "GOOD", "FINE", "MASTERWORK", "ARTWORK"])


func test_a_tier_without_a_definition_is_found_as_null() -> void:
	var config := QualityConfig.new()

	assert_null(config.get_tier_def(TIER.GOOD))


func test_a_missing_tier_is_rejected() -> void:
	var config := _valid_config()
	config.tiers.pop_back()

	assert_string_contains(" ".join(config.validate()), "ARTWORK")


func test_a_double_tier_is_rejected() -> void:
	var config := _valid_config()
	config.tiers.append(config.tiers[1].duplicate())

	assert_string_contains(" ".join(config.validate()), "doppelt")


func test_chances_above_100_percent_are_rejected() -> void:
	var config := _valid_config()
	config.get_tier_def(TIER.GOOD).chance_start = 0.9
	config.get_tier_def(TIER.GOOD).chance_max = 0.9
	config.get_tier_def(TIER.FINE).chance_start = 0.2
	config.get_tier_def(TIER.FINE).chance_max = 0.2

	assert_string_contains(" ".join(config.validate()), "Summe der Chancen")


func test_a_max_chance_below_the_start_chance_is_rejected() -> void:
	var config := _valid_config()
	config.get_tier_def(TIER.GOOD).chance_max = 0.1

	assert_string_contains(" ".join(config.validate()), "chance_max")


func test_normal_has_no_chance_and_no_bonus() -> void:
	var config := _valid_config()
	config.get_tier_def(TIER.NORMAL).chance_start = 0.1
	config.get_tier_def(TIER.NORMAL).stat_bonus = 0.1

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "chance_start")
	assert_string_contains(problems, "stat_bonus")


func test_a_negative_bonus_and_an_invisible_color_are_rejected() -> void:
	var tier_def := QualityTierDef.new()
	tier_def.tier = TIER.GOOD
	tier_def.display_name = " "
	tier_def.stat_bonus = -0.1
	tier_def.color = Color(1, 1, 1, 0)

	var problems := " ".join(tier_def.validate())

	assert_string_contains(problems, "display_name")
	assert_string_contains(problems, "stat_bonus")
	assert_string_contains(problems, "color")


func test_levels_to_max_and_pity_threshold_must_be_positive() -> void:
	var config := _valid_config()
	config.levels_to_max = 0
	config.pity_threshold_masterwork = 0

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "levels_to_max")
	assert_string_contains(problems, "pity_threshold_masterwork")


func test_a_double_skill_in_the_quality_list_is_rejected() -> void:
	var config := _valid_config()
	config.quality_enabled_skills = [Skills.SkillType.JEWELCRAFTING, Skills.SkillType.JEWELCRAFTING]

	assert_string_contains(" ".join(config.validate()), "quality_enabled_skills")


func test_the_boss_bar_texts_need_their_placeholders() -> void:
	var config := _valid_config()
	config.bar_charges_format = "{name} ohne Ladungen"
	config.bar_used_format = "verbraucht"

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "bar_charges_format")
	assert_string_contains(problems, "bar_used_format")


func test_the_used_alpha_must_be_between_0_and_1() -> void:
	var config := _valid_config()
	config.bar_used_alpha = 1.5

	assert_string_contains(" ".join(config.validate()), "bar_used_alpha")
