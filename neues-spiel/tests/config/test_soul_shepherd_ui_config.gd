extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 10, Regel 8 und 12): die Texte,
# Ansagen und Töne des Seelenhirten. Alle `.tres` der Klasse sind gültig, jeder leere Text wird mit
# Namen gemeldet; die Ansagen sind die des PRD (dazu „Berserker!“, Entscheidung mit Daniel). Was in
# den Sätzen steht, prüft `test_soul_shepherd_info_builder.gd`.

const CONFIG_DIRECTORY: String = "res://src/config"


func test_all_soul_shepherd_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SoulShepherdUiConfig)

	assert_gt(all_configs.size(), 0, "Keine SoulShepherdUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as SoulShepherdUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_every_empty_text_is_reported_by_name() -> void:
	var checked := 0
	for property_info in SoulShepherdUiConfig.new().get_property_list():
		var property_name := str(property_info["name"])
		if property_info["type"] != TYPE_STRING or property_name == "resource_name":
			continue
		if not (int(property_info["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var config := SoulShepherdUiConfig.new()
		config.set(property_name, "   ")
		checked += 1

		assert_string_contains(" ".join(config.validate()), property_name, property_name)
	assert_gt(checked, 50, "alle Texte geprüft")


func test_the_announcements_are_those_of_the_prd() -> void:
	var config := SoulShepherdUiConfig.new()

	assert_true(config.announcements_enabled)
	assert_eq(config.announce_soul, "Opferseele!")
	assert_eq(config.announce_harvest, "Seelenernte – zerstöre die Anker!")
	assert_eq(config.announce_cage, "Gefangen!")
	assert_eq(config.announce_flood, "Seelenflut!")
	assert_eq(config.announce_berserk, "Berserker!")
	assert_eq(config.cast_almost_full_fraction, 0.8)


func test_bad_harvest_names_and_fraction_are_rejected() -> void:
	var config := SoulShepherdUiConfig.new()
	config.harvest_numbers = ["I"] as Array[String]
	config.cast_almost_full_fraction = 1.5

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "harvest_numbers")
	assert_string_contains(problems, "cast_almost_full_fraction")


func test_the_new_pages_of_the_window_have_labels() -> void:
	var labels := (
		load("res://src/config/dungeon/dungeon_info_ui_config.tres") as DungeonInfoUiConfig
	)

	assert_eq(labels.get_category_label(InfoSection.Category.BOSS_ADDS), "Adds und Ziele")
	assert_eq(labels.get_category_label(InfoSection.Category.BOSS_STAGES), "Phasen")
	assert_eq(labels.get_category_label(InfoSection.Category.BOSS_EQUIPMENT), "Ausrüstung")
	assert_eq(labels.validate(), [] as Array[String])
