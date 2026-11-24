extends GutTest

# Neu, ohne TS-Vorlage (PRD Einschmelzen 3.4, 3.5, Regel 8): die Texte des Einschmelzens.

const CONFIG_DIRECTORY: String = "res://src/config"


func test_all_salvage_ui_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SalvageUiConfig)

	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as SalvageUiConfig).validate(), [] as Array[String], config.resource_path)


func test_an_empty_button_text_is_refused() -> void:
	var config := SalvageUiConfig.new()
	config.salvage_button = " "

	assert_string_contains(" ".join(config.validate()), "salvage_button")


func test_a_missing_placeholder_is_refused() -> void:
	var config := SalvageUiConfig.new()
	config.xp_format = "+{xp} XP"

	assert_string_contains(" ".join(config.validate()), "{skill}")


func test_masterwork_as_default_bulk_tier_is_refused() -> void:
	var config := SalvageUiConfig.new()
	config.bulk_default_max_tier = ItemQuality.Tier.MASTERWORK

	assert_string_contains(" ".join(config.validate()), "bulk_default_max_tier")


func test_the_skill_names_come_from_the_config() -> void:
	var config := SalvageUiConfig.new()

	assert_eq(config.get_skill_name(Skills.SkillType.SMITHING), "Schmiede")
	assert_eq(config.get_skill_name(Skills.SkillType.JEWELCRAFTING), "Juwelier")


func test_frames_are_never_preselected() -> void:
	var config := SalvageUiConfig.new()
	config.bulk_default_kinds = [ItemCategory.Kind.FRAME] as Array[ItemCategory.Kind]

	assert_string_contains(" ".join(config.validate()), "bulk_default_kinds")
