extends GutTest

# Die Texte des Detail-Fensters eines Items (`ItemDetailUiConfig`, früher `UpgradeUiConfig`; die
# Texte des Verbesserns sind mit dem Item-Umbau entfallen, PRD Item-Affixe 5).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der echten Config.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/item_detail_ui_config.tres"


func _problems_text(config: ItemDetailUiConfig) -> String:
	return " ".join(config.validate())


func test_all_item_detail_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ItemDetailUiConfig)

	assert_gt(all_configs.size(), 0, "Keine ItemDetailUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as ItemDetailUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_its_texts() -> void:
	var config := load(CONFIG_PATH) as ItemDetailUiConfig
	assert_not_null(config, "%s lässt sich nicht als ItemDetailUiConfig laden" % CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.panel_title, "Item")
	assert_eq(config.no_selection, "Rechtsklick auf ein Item zeigt seine Details.")
	assert_eq(config.stats_heading, "Werte")
	assert_eq(config.rune_heading, "Runen")
	assert_eq(config.more_actions_heading, "Weitere Aktionen")
	assert_eq(config.destroy_button, "Zerstören")
	assert_eq(config.destroy_confirm_button, "Ja, zerstören")
	assert_eq(config.destroy_cancel_button, "Abbrechen")
	assert_eq(config.destroy_confirm_format % "Hut", "Hut wirklich zerstören? Das ist endgültig.")


func test_the_real_config_has_a_window_width() -> void:
	var config := load(CONFIG_PATH) as ItemDetailUiConfig

	assert_eq(config.panel_width_px, 340)


func test_a_window_width_of_zero_or_less_is_rejected() -> void:
	for bad_width: int in [0, -1]:
		var config := ItemDetailUiConfig.new()
		config.panel_width_px = bad_width

		assert_string_contains(_problems_text(config), "panel_width_px")


func test_a_default_config_has_no_problems() -> void:
	assert_eq(ItemDetailUiConfig.new().validate(), [] as Array[String])


func test_an_empty_text_is_rejected() -> void:
	for property_name: String in [
		"panel_title",
		"no_selection",
		"stats_heading",
		"rune_heading",
		"more_actions_heading",
		"destroy_button",
		"destroy_confirm_button",
		"destroy_cancel_button"
	]:
		var config := ItemDetailUiConfig.new()
		config.set(property_name, " ")

		assert_string_contains(_problems_text(config), property_name)


func test_a_destroy_question_needs_the_name_of_the_item() -> void:
	var config := ItemDetailUiConfig.new()
	config.destroy_confirm_format = "Wirklich zerstören?"

	assert_string_contains(_problems_text(config), "destroy_confirm_format")
