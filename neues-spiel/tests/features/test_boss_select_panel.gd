extends UiStateTestCase

# Neu, ohne Vorbild in TheIdle (dort öffnet der Boss-Knopf den einen Kampf sofort): Die Boss-Auswahl
# zeigt eine Kachel je Boss der Inhalte (Name, Versuche und Siege) in der Reihenfolge von
# `GameContent.boss_encounters`. Sie liest nur den `GameState` und frischt bei jedem Signal auf,
# das die Zahlen ändert. Kacheln: test_boss_select_tiles.gd; Detailfenster mit Stufen und Kampf:
# test_boss_detail_window.gd; in die Hauptszene eingebunden: test_main_fullscreen.gd.

const BossSelectPanelScene = preload("res://src/features/boss_arena/boss_select_panel.tscn")
const WARLOCK_ARENA_PATH: String = "res://src/features/boss_arena/boss_arena.tscn"
const DEATHKNIGHT_ARENA_PATH: String = "res://src/features/boss_arena/deathknight_arena.tscn"


func _build_panel() -> BossSelectPanel:
	return add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel


func _names_of(panel: BossSelectPanel) -> Array[String]:
	var names: Array[String] = []
	for tile in panel.get_tiles():
		names.append(tile.get_name_text())
	return names


func _played_save_with_records(records: Dictionary[String, BossRecord]) -> SaveData:
	return SaveData.create_new(game_content).with_boss_records(records)


# Ohne Spiel


func test_before_the_game_is_loaded_there_is_a_note_and_no_tile() -> void:
	var panel := _build_panel()

	assert_true((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_eq(
		(panel.get_node("%NotLoadedLabel") as Label).text, "Der Spielstand ist noch nicht geladen."
	)
	assert_eq(panel.get_tiles().size(), 0)


func test_loading_the_game_shows_the_tiles() -> void:
	var panel := _build_panel()

	start_game_with(SaveData.create_new(game_content))

	assert_false((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_eq(panel.get_tiles().size(), 4)


# Mit Spiel


func test_the_title_and_intro_come_from_the_config() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()

	assert_eq((panel.get_node("%Panel") as TitledPanel).title, "Boss-Auswahl")
	assert_eq(
		(panel.get_node("%IntroLabel") as Label).text,
		"Wähle einen Boss, gegen den du kämpfen willst."
	)


func test_there_is_one_tile_per_boss_in_the_order_of_the_content() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()

	assert_eq(
		_names_of(panel),
		["Warlock", "Deathknight", "Der Seelenhirte", "Der Archivar"] as Array[String]
	)


func test_a_switched_off_boss_is_not_offered() -> void:
	# Feature-Schalter (PRD Boss3_Seelenhirte, Abschnitt 7): Die anderen Bosse bleiben.
	start_game_with(SaveData.create_new(game_content))
	var panel := BossSelectPanelScene.instantiate() as BossSelectPanel
	var roster := panel.roster.duplicate() as BossRoster
	var entries: Array[BossEntry] = []
	for entry in roster.entries:
		var copy := entry.duplicate() as BossEntry
		copy.enabled = entry.boss_id != "soul_shepherd"
		entries.append(copy)
	roster.entries = entries
	panel.roster = roster
	add_child_autofree(panel)

	assert_eq(_names_of(panel), ["Warlock", "Deathknight", "Der Archivar"] as Array[String])


func test_a_new_character_has_no_attempts_and_no_wins() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()

	for tile in panel.get_tiles():
		assert_eq(tile.get_record_text(), "Versuche: 0  ·  Siege: 0")


func test_each_boss_shows_its_own_attempts_and_wins() -> void:
	var records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(5, 2, 90000, 1, "0.1.0"),
		"deathknight": BossRecord.create(3, 0, -1, 0, "")
	}
	start_game_with(_played_save_with_records(records))
	var panel := _build_panel()

	assert_eq(panel.get_tiles()[0].get_record_text(), "Versuche: 5  ·  Siege: 2  ·  Bestzeit: 1:30")
	assert_eq(panel.get_tiles()[1].get_record_text(), "Versuche: 3  ·  Siege: 0")


# Auffrischen


func test_a_booked_result_updates_the_numbers() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()

	GameState.record_boss_result("deathknight", true, 60000, 1, "0.1.0")

	assert_eq(panel.get_tiles().size(), 4, "die Kacheln werden neu gebaut, nicht verdoppelt")
	assert_eq(panel.get_tiles()[1].get_record_text(), "Versuche: 1  ·  Siege: 1  ·  Bestzeit: 1:00")
	assert_eq(panel.get_tiles()[0].get_record_text(), "Versuche: 0  ·  Siege: 0")


func test_a_booked_result_updates_an_open_window_too() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()
	panel.get_tiles()[1].activated.emit()

	GameState.record_boss_result("deathknight", true, 60000, 1, "0.1.0")

	assert_true(panel.get_detail_window().is_open())
	assert_eq(
		(panel.get_detail_window().get_node("%RecordLabel") as Label).text,
		"Versuche: 1  ·  Siege: 1  ·  Bestzeit: 1:00"
	)


func test_a_boss_missing_in_the_roster_gets_no_tile() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()
	var smaller_roster := BossRoster.new()
	smaller_roster.entries = [panel.roster.get_entry("warlock")] as Array[BossEntry]
	panel.roster = smaller_roster

	panel.refresh()

	assert_eq(_names_of(panel), ["Warlock"] as Array[String])
