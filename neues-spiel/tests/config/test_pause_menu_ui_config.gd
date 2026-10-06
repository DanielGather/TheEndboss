extends GutTest

# Neu (die Referenz hat kein Pausenmenü): die Texte des Pausenmenüs, das Boss-Kampf und Dungeon
# teilen. Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft.

const CONFIG_DIRECTORY: String = "res://src/config"
const UI_CONFIG_PATH: String = "res://src/config/pause_menu_ui_config.tres"
const TEXT_PROPERTIES: Array[String] = ["pause_title", "resume_button", "forfeit_button"]


func test_all_pause_menu_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, PauseMenuUiConfig)

	assert_gt(all_configs.size(), 0, "Keine PauseMenuUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as PauseMenuUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_texts() -> void:
	var config := load(UI_CONFIG_PATH) as PauseMenuUiConfig

	assert_eq(config.pause_title, "Pause")
	assert_eq(config.resume_button, "Weiterspielen")
	assert_eq(config.forfeit_button, "Aufgeben")


func test_an_empty_text_is_rejected() -> void:
	for property_name in TEXT_PROPERTIES:
		var config := PauseMenuUiConfig.new()
		config.set(property_name, " ")

		assert_string_contains(" ".join(config.validate()), property_name)
