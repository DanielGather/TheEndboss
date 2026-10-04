extends GutTest

# Portiert aus smithingUi.config.ts (TheIdle), ohne TS-Test (die Referenz hat keinen dafür).
# `SMITHING_TEXT_UI` ist dort ein Objekt mit drei Texten des Schmiede-Fensters (`nothingSelected`,
# `noStats`, `craftButton`); hier die Config-Resource `SmithingUiConfig`. Dazu kommen die Texte,
# die die Referenz fest in `SmithingPanel.tsx` und `RecipeDetail.tsx` schreibt (Titel,
# Überschriften, "Schmiede-Level N", "Belohnung: +N XP"), damit alle Texte der Schmiede an einer
# Stelle stehen.
# Die Meldungen unter dem Herstellen-Knopf (Level, Material, Lager voll) kommen wie in der
# Referenz aus der Domain (`plan_smithing_craft`) und stehen nicht hier.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# gegen die Texte der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config"
const SMITHING_UI_CONFIG_PATH: String = "res://src/config/smithing_ui_config.tres"


func test_all_smithing_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SmithingUiConfig)

	assert_gt(all_configs.size(), 0, "Keine SmithingUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as SmithingUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_texts_of_the_reference_project() -> void:
	# SMITHING_TEXT_UI: nothingSelected, noStats, craftButton; dazu die festen Texte aus
	# SmithingPanel.tsx ("Schmiede") und RecipeDetail.tsx ("Werte", "Materialien", "Belohnung: +N XP",
	# "Schmiede-Level N").
	var config := load(SMITHING_UI_CONFIG_PATH) as SmithingUiConfig
	assert_not_null(
		config, "%s lässt sich nicht als SmithingUiConfig laden" % SMITHING_UI_CONFIG_PATH
	)
	if config == null:
		return

	assert_eq(config.panel_title, "Schmiede")
	assert_eq(config.skill_name, "Schmiede")
	assert_eq(
		config.nothing_selected, "Wähle links ein Item aus, um Werte und Materialien zu sehen."
	)
	assert_eq(config.stats_heading, "Werte")
	assert_eq(config.no_stats, "Keine Werte")
	assert_eq(config.materials_heading, "Materialien")
	assert_eq(config.level_format % 3, "Schmiede-Level 3")
	assert_eq(config.reward_format % 30, "Belohnung: +30 XP")
	assert_eq(config.craft_button, "Herstellen")


func test_the_real_config_has_a_german_message_for_a_finished_craft() -> void:
	var config := load(SMITHING_UI_CONFIG_PATH) as SmithingUiConfig

	assert_eq(config.crafted_format % ["Kupferhut", 30], "Kupferhut hergestellt, +30 XP.")
	assert_eq(config.not_loaded, "Der Spielstand ist noch nicht geladen.")


func test_a_default_config_has_no_problems() -> void:
	assert_eq(SmithingUiConfig.new().validate(), [] as Array[String])


func test_an_empty_text_is_rejected() -> void:
	for property_name: String in [
		"panel_title",
		"skill_name",
		"not_loaded",
		"nothing_selected",
		"stats_heading",
		"no_stats",
		"materials_heading",
		"craft_button"
	]:
		var config := SmithingUiConfig.new()
		config.set(property_name, "")

		assert_string_contains(" ".join(config.validate()), property_name)


func test_a_level_format_without_a_number_is_rejected() -> void:
	var config := SmithingUiConfig.new()
	config.level_format = "Schmiede-Level"

	assert_string_contains(" ".join(config.validate()), "level_format")


func test_a_reward_format_without_a_number_is_rejected() -> void:
	var config := SmithingUiConfig.new()
	config.reward_format = "Belohnung"

	assert_string_contains(" ".join(config.validate()), "reward_format")


func test_a_crafted_format_needs_the_name_and_the_xp() -> void:
	var without_name := SmithingUiConfig.new()
	without_name.crafted_format = "hergestellt, +%d XP."
	var without_xp := SmithingUiConfig.new()
	without_xp.crafted_format = "%s hergestellt."

	assert_string_contains(" ".join(without_name.validate()), "crafted_format")
	assert_string_contains(" ".join(without_xp.validate()), "crafted_format")


func test_a_format_with_the_wrong_order_of_placeholders_is_rejected() -> void:
	var config := SmithingUiConfig.new()
	config.crafted_format = "+%d XP für %s."

	assert_string_contains(" ".join(config.validate()), "crafted_format")
