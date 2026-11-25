extends GutTest

# Neu, ohne Vorbild in TheIdle: die Bosse als Teil der Inhalte (`GameContent.boss_encounters`: ID,
# Name und Zeiten je Boss, Reihenfolge der Boss-Auswahl). Ein Boss, der in den Inhalten fehlt, ist
# dem Spiel unbekannt. Regel 8: Die Config-Dateien prüfen sich selbst, hier zusätzlich die Verweise
# untereinander. Das `BossRoster` mit den Arenen: test_boss_roster.gd.

const CONFIG_DIRECTORY: String = "res://src/config"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var game_content: GameContent


func before_all() -> void:
	game_content = load(GAME_CONTENT_PATH) as GameContent


func _encounter(boss_id: String, display_name: String) -> BossEncounterConfig:
	var encounter := BossEncounterConfig.new()
	encounter.boss_id = boss_id
	encounter.display_name = display_name
	return encounter


func _content_with(encounters: Array[BossEncounterConfig]) -> GameContent:
	var content := GameContent.new()
	content.boss_encounters = encounters
	return content


# Die Bosse in den Inhalten


func test_all_boss_encounter_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BossEncounterConfig)

	assert_gte(all_configs.size(), 2, "Warlock und Deathknight")
	for config in all_configs:
		assert_eq(
			(config as BossEncounterConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_content_has_all_four_bosses_in_order() -> void:
	var ids: Array[String] = []
	var names: Array[String] = []
	for encounter in game_content.boss_encounters:
		ids.append(encounter.boss_id)
		names.append(encounter.display_name)

	assert_eq(ids, ["warlock", "deathknight", "soul_shepherd", "archivist"] as Array[String])
	assert_eq(names, ["Warlock", "Deathknight", "Der Seelenhirte", "Der Archivar"] as Array[String])


func test_get_boss_encounter_finds_a_boss_by_its_id() -> void:
	assert_eq(game_content.get_boss_encounter("deathknight").display_name, "Deathknight")
	assert_eq(game_content.get_boss_encounter("warlock").display_name, "Warlock")
	assert_null(game_content.get_boss_encounter("no_such_boss"))
	assert_null(game_content.get_boss_encounter(""))


func test_warlock_and_deathknight_have_loot_tables_and_the_soul_shepherd_not_yet() -> void:
	assert_not_null(game_content.get_boss_loot_table("deathknight"), "seit PRD Boss2 Etappe 7")
	assert_null(game_content.get_boss_loot_table("soul_shepherd"))
	assert_null(game_content.get_boss_loot_table("archivist"), "Beute kommt später")
	assert_not_null(game_content.get_boss_loot_table("warlock"))


func test_every_loot_table_belongs_to_a_known_boss() -> void:
	for loot_table in game_content.boss_loot_tables:
		assert_not_null(game_content.get_boss_encounter(loot_table.boss_id), loot_table.boss_id)


func test_a_loot_table_of_an_unknown_boss_is_rejected() -> void:
	var content := game_content.duplicate() as GameContent
	content.boss_encounters = [game_content.boss_encounters[1]] as Array[BossEncounterConfig]

	assert_string_contains(
		" ".join(content.validate()), 'Beute "warlock": der Boss steht nicht in boss_encounters'
	)


func test_the_real_content_is_valid_with_both_bosses() -> void:
	assert_eq(game_content.validate(), [] as Array[String])


func test_an_encounter_needs_a_name_and_an_id() -> void:
	var encounter := BossEncounterConfig.new()
	encounter.display_name = " "
	encounter.boss_id = ""

	var problems := " ".join(encounter.validate())

	assert_string_contains(problems, "boss_id")
	assert_string_contains(problems, "display_name")


func test_a_duplicate_boss_id_in_the_content_is_rejected() -> void:
	var content := _content_with(
		[_encounter("warlock", "Warlock"), _encounter("warlock", "Noch ein Warlock")]
	)

	assert_string_contains(" ".join(content._validate_boss_encounters()), "doppelte boss_id")


func test_a_missing_encounter_entry_is_rejected() -> void:
	var content := _content_with([null] as Array[BossEncounterConfig])

	assert_string_contains(
		" ".join(content._validate_boss_encounters()), "boss_encounters[0] fehlt"
	)


func test_a_problem_of_an_encounter_is_reported_with_the_boss() -> void:
	var content := _content_with([_encounter("deathknight", "")])

	assert_string_contains(" ".join(content._validate_boss_encounters()), 'Boss "deathknight"')
