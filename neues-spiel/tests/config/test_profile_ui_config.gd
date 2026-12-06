extends GutTest

# Neu, ohne Vorbild in TheIdle: die Texte der Profil-Seite (PRD GUI-Untermenüs P10). Regel 8:
# Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Texte.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/profile_ui_config.tres"


func test_all_profile_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ProfileUiConfig)

	assert_gt(all_configs.size(), 0, "Keine ProfileUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as ProfileUiConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_german_headings() -> void:
	var config := load(CONFIG_PATH) as ProfileUiConfig

	assert_eq(config.page_title, "Profil")
	assert_eq(config.stats_title, "Konto-Statistik")
	assert_eq(
		config.group_headings, ["Allgemein", "Bosse", "Dungeon", "Schatz-Goblins"] as Array[String]
	)
	assert_eq(config.reset_section_title, "Zurücksetzen")


func test_no_group_has_more_than_seven_tiles() -> void:
	# PRD GUI-Untermenüs G3: je Gruppe höchstens ~7 gleichrangige Elemente.
	for group_tile_count in ProfileUiConfig.GROUP_TILE_COUNTS:
		assert_between(group_tile_count, 1, 7)


func test_the_explanations_say_what_is_lost_and_what_stays() -> void:
	var config := load(CONFIG_PATH) as ProfileUiConfig

	assert_string_contains(config.reset_explanation, "Konto-Statistik")
	assert_string_contains(config.reset_explanation, "Nur die Einstellungen bleiben")
	assert_string_contains(config.restart_explanation, "Die Konto-Statistik bleibt")
	assert_false(config.restart_explanation.contains("Gesamtlevel"), "es gibt keins mehr")


func test_an_empty_text_is_reported() -> void:
	var config := ProfileUiConfig.new()
	config.restart_explanation = " "

	assert_eq(config.validate(), ["restart_explanation ist leer"] as Array[String])


func test_a_missing_tile_label_is_reported() -> void:
	var config := ProfileUiConfig.new()
	config.tile_labels.pop_back()

	assert_eq(config.validate(), ["tile_labels hat 10 Einträge statt 11"] as Array[String])


func test_a_missing_group_heading_is_reported() -> void:
	var config := ProfileUiConfig.new()
	config.group_headings.pop_back()

	assert_eq(config.validate(), ["group_headings hat 3 Einträge statt 4"] as Array[String])
