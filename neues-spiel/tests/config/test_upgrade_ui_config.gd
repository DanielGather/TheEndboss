extends GutTest

# Portiert aus `GRID_UPGRADE_UI` in inventoryGridUi.config.ts (TheIdle): `noSelectionText`
# ("Rechtsklick auf ein Item, um es zu verbessern.") und `upgradeButton` ("Verbessern"). Die
# übrigen Texte des Verbessern-Fensters schreibt die Referenz fest in `UpgradePanel.tsx`
# ("Verbessern", "Nicht verbesserbar", "Stufe N / M", "· +N % auf alle Werte", "Nächste Stufe: +N %
# (gesamt +M %)", "Kosten", "Höchste Stufe erreicht."); hier stehen alle in `UpgradeUiConfig`
# (wie `SmithingUiConfig`, PATTERNS 23). Die Meldung, warum ein Verbessern nicht geht, kommt wie
# in der Referenz aus der Domain (`plan_item_upgrade`, Codes `ITEM_UPGRADE_*`) und steht nicht hier.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# gegen die Texte der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config"
const UPGRADE_UI_CONFIG_PATH: String = "res://src/config/upgrade_ui_config.tres"


func _problems_text(config: UpgradeUiConfig) -> String:
	return " ".join(config.validate())


func test_all_upgrade_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, UpgradeUiConfig)

	assert_gt(all_configs.size(), 0, "Keine UpgradeUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as UpgradeUiConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_texts_of_the_reference_project() -> void:
	var config := load(UPGRADE_UI_CONFIG_PATH) as UpgradeUiConfig
	assert_not_null(
		config, "%s lässt sich nicht als UpgradeUiConfig laden" % UPGRADE_UI_CONFIG_PATH
	)
	if config == null:
		return

	assert_eq(config.panel_title, "Verbessern")
	assert_eq(config.no_selection, "Rechtsklick auf ein Item, um es zu verbessern.")
	assert_eq(config.upgrade_button, "Verbessern")
	assert_eq(config.not_upgradable, "Nicht verbesserbar")
	assert_eq(config.max_level_reached, "Höchste Stufe erreicht.")
	assert_eq(config.cost_heading, "Kosten")


func test_the_level_line_is_built_like_the_reference() -> void:
	# "Stufe 1 / 3" und, ab Stufe 1, " · +5 % auf alle Werte".
	var config := load(UPGRADE_UI_CONFIG_PATH) as UpgradeUiConfig

	assert_eq(config.level_format % [1, 3], "Stufe 1 / 3")
	assert_eq(config.level_bonus_format % "5", " · +5 % auf alle Werte")


func test_the_next_step_heading_is_built_like_the_reference() -> void:
	# "Nächste Stufe: +5 % (gesamt +10 %)" (ohne Nachkommastellen, wenn die Zahl ganz ist).
	var config := load(UPGRADE_UI_CONFIG_PATH) as UpgradeUiConfig

	assert_eq(config.next_step_format % ["5", "10"], "Nächste Stufe: +5 % (gesamt +10 %)")


func test_a_cost_line_shows_owned_and_needed_quantity() -> void:
	# "{Name}: {vorhanden} / {nötig}".
	var config := load(UPGRADE_UI_CONFIG_PATH) as UpgradeUiConfig

	assert_eq(config.cost_format % ["Eisenbarren", 2, 5], "Eisenbarren: 2 / 5")


func test_a_default_config_has_no_problems() -> void:
	assert_eq(UpgradeUiConfig.new().validate(), [] as Array[String])


func test_an_empty_text_is_rejected() -> void:
	for property_name: String in [
		"panel_title",
		"no_selection",
		"upgrade_button",
		"not_upgradable",
		"max_level_reached",
		"cost_heading"
	]:
		var config := UpgradeUiConfig.new()
		config.set(property_name, " ")

		assert_string_contains(_problems_text(config), property_name)


func test_a_level_format_needs_two_numbers() -> void:
	var config := UpgradeUiConfig.new()
	config.level_format = "Stufe %d"

	assert_string_contains(_problems_text(config), "level_format")


func test_a_level_format_with_text_placeholders_is_rejected() -> void:
	var config := UpgradeUiConfig.new()
	config.level_format = "Stufe %s / %s"

	assert_string_contains(_problems_text(config), "level_format")


func test_a_level_bonus_format_needs_a_text_placeholder() -> void:
	var config := UpgradeUiConfig.new()
	config.level_bonus_format = " · auf alle Werte"

	assert_string_contains(_problems_text(config), "level_bonus_format")


func test_a_next_step_format_needs_two_text_placeholders() -> void:
	var config := UpgradeUiConfig.new()
	config.next_step_format = "Nächste Stufe: +%s %%"

	assert_string_contains(_problems_text(config), "next_step_format")


func test_a_cost_format_needs_name_then_owned_then_needed() -> void:
	var config := UpgradeUiConfig.new()
	config.cost_format = "%d / %d: %s"

	assert_string_contains(_problems_text(config), "cost_format")


func test_a_cost_format_without_the_quantities_is_rejected() -> void:
	var config := UpgradeUiConfig.new()
	config.cost_format = "%s"

	assert_string_contains(_problems_text(config), "cost_format")


func test_a_cost_format_with_only_one_quantity_is_rejected() -> void:
	var config := UpgradeUiConfig.new()
	config.cost_format = "%s: %d"

	assert_string_contains(_problems_text(config), "cost_format")


func test_a_cost_format_with_three_quantities_is_rejected() -> void:
	var config := UpgradeUiConfig.new()
	config.cost_format = "%s: %d / %d / %d"

	assert_string_contains(_problems_text(config), "cost_format")


func test_a_cost_format_with_two_names_is_rejected() -> void:
	var config := UpgradeUiConfig.new()
	config.cost_format = "%s %s: %d / %d"

	assert_string_contains(_problems_text(config), "cost_format")
