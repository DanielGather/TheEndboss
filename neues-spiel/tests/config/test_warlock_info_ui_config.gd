extends GutTest

# Zu den Texten des Boss-Regeln-Fensters (Regel 12) gibt es keine Referenz in TheIdle. Regel 8: alle
# `.tres` der Klasse laden und `validate()` aufrufen, dazu die Prüfung jedes einzelnen Textes. Was
# in den Sätzen steht und welche Zahlen sie bekommen, prüft `test_warlock_info_builder.gd`.

const CONFIG_DIRECTORY: String = "res://src/config"


func test_all_warlock_info_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, WarlockInfoUiConfig)

	assert_gt(all_configs.size(), 0, "Keine WarlockInfoUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as WarlockInfoUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_a_default_config_is_valid() -> void:
	assert_eq(WarlockInfoUiConfig.new().validate(), [] as Array[String])


func test_every_empty_text_is_reported_by_name() -> void:
	for property_info in WarlockInfoUiConfig.new().get_property_list():
		var property_name := str(property_info["name"])
		if property_info["type"] != TYPE_STRING or property_name == "resource_name":
			continue
		if not (int(property_info["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var config := WarlockInfoUiConfig.new()
		config.set(property_name, "   ")

		assert_string_contains(" ".join(config.validate()), property_name, property_name)


func test_the_pages_of_the_window_have_labels() -> void:
	var labels := (
		load("res://src/config/dungeon/dungeon_info_ui_config.tres") as DungeonInfoUiConfig
	)

	assert_eq(labels.get_category_label(InfoSection.Category.BOSS_ATTACKS), "Angriffe")
	assert_eq(labels.get_category_label(InfoSection.Category.BOSS_PHASES), "Phasen und Wut")
	assert_eq(labels.validate(), [] as Array[String])
