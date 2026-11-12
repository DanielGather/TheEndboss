extends UiStateTestCase

# Neu, ohne Vorbild in TheIdle (dort öffnet der Boss-Knopf den einen Kampf sofort): Die Boss-Auswahl
# zeigt eine Zeile je Boss der Inhalte (Name, Versuche und Siege, Knopf "Kampf beginnen") in der
# Reihenfolge von `GameContent.boss_encounters` und bittet mit `fullscreen_scene_requested` um die
# Arena des gewählten Boss. Sie liest nur den `GameState` und frischt bei jedem Signal auf, das die
# Zahlen ändert. In die Hauptszene eingebunden: test_main_fullscreen.gd.

const BossSelectPanelScene = preload("res://src/features/boss_arena/boss_select_panel.tscn")
const WARLOCK_ARENA_PATH: String = "res://src/features/boss_arena/boss_arena.tscn"
const DEATHKNIGHT_ARENA_PATH: String = "res://src/features/boss_arena/deathknight_arena.tscn"


func _build_panel() -> BossSelectPanel:
	return add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel


func _name_of(row: BossSelectRow) -> String:
	return (row.get_node("%NameLabel") as Label).text


func _record_of(row: BossSelectRow) -> String:
	return (row.get_node("%RecordLabel") as Label).text


func _button_of(row: BossSelectRow) -> Button:
	return row.get_node("%FightButton") as Button


func _played_save_with_records(records: Dictionary[String, BossRecord]) -> SaveData:
	return SaveData.create_new(game_content).with_boss_records(records)


# Ohne Spiel


func test_before_the_game_is_loaded_there_is_a_note_and_no_row() -> void:
	var panel := _build_panel()

	assert_true((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_eq(
		(panel.get_node("%NotLoadedLabel") as Label).text, "Der Spielstand ist noch nicht geladen."
	)
	assert_eq(panel.get_rows().size(), 0)


func test_loading_the_game_shows_the_rows() -> void:
	var panel := _build_panel()

	start_game_with(SaveData.create_new(game_content))

	assert_false((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_eq(panel.get_rows().size(), 3)


# Mit Spiel


func test_the_title_and_intro_come_from_the_config() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()

	assert_eq((panel.get_node("%Panel") as TitledPanel).title, "Boss-Auswahl")
	assert_eq(
		(panel.get_node("%IntroLabel") as Label).text,
		"Wähle einen Boss, gegen den du kämpfen willst."
	)


func test_there_is_one_row_per_boss_in_the_order_of_the_content() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()

	var names: Array[String] = []
	for row in panel.get_rows():
		names.append(_name_of(row))

	assert_eq(names, ["Warlock", "Deathknight", "Der Seelenhirte"] as Array[String])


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

	var names: Array[String] = []
	for row in panel.get_rows():
		names.append(_name_of(row))

	assert_eq(names, ["Warlock", "Deathknight"] as Array[String])


func test_a_new_character_has_no_attempts_and_no_wins() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()

	for row in panel.get_rows():
		assert_eq(_record_of(row), "Versuche: 0  ·  Siege: 0")


func test_every_row_has_the_fight_button() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()

	for row in panel.get_rows():
		assert_eq(_button_of(row).text, "Kampf beginnen")


func test_each_boss_shows_its_own_attempts_and_wins() -> void:
	var records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(5, 2, 90000, 1, "0.1.0"),
		"deathknight": BossRecord.create(3, 0, -1, 0, "")
	}
	start_game_with(_played_save_with_records(records))
	var panel := _build_panel()

	assert_eq(_record_of(panel.get_rows()[0]), "Versuche: 5  ·  Siege: 2  ·  Bestzeit: 1:30")
	assert_eq(_record_of(panel.get_rows()[1]), "Versuche: 3  ·  Siege: 0")


func test_the_fight_button_asks_for_the_arena_of_its_boss() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()
	watch_signals(panel)

	_button_of(panel.get_rows()[1]).pressed.emit()

	assert_signal_emit_count(panel, "fullscreen_scene_requested", 1)
	var requested_scene: PackedScene = get_signal_parameters(panel, "fullscreen_scene_requested")[0]
	assert_eq(requested_scene.resource_path, DEATHKNIGHT_ARENA_PATH)


func test_the_first_row_asks_for_the_warlock_arena() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()
	watch_signals(panel)

	_button_of(panel.get_rows()[0]).pressed.emit()

	var requested_scene: PackedScene = get_signal_parameters(panel, "fullscreen_scene_requested")[0]
	assert_eq(requested_scene.resource_path, WARLOCK_ARENA_PATH)


func test_the_panel_changes_nothing_in_the_game_state() -> void:
	start_game_with(SaveData.create_new(game_content))
	var state_before := GameState.save_data
	var panel := _build_panel()

	_button_of(panel.get_rows()[0]).pressed.emit()

	assert_same(GameState.save_data, state_before)
	assert_eq(repository.saved_documents.size(), 0)


# Auffrischen


func test_a_booked_result_updates_the_numbers() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()

	GameState.record_boss_result("deathknight", true, 60000, 1, "0.1.0")

	assert_eq(panel.get_rows().size(), 3, "die Zeilen werden neu gebaut, nicht verdoppelt")
	assert_eq(_record_of(panel.get_rows()[1]), "Versuche: 1  ·  Siege: 1  ·  Bestzeit: 1:00")
	assert_eq(_record_of(panel.get_rows()[0]), "Versuche: 0  ·  Siege: 0")


func test_a_boss_missing_in_the_roster_gets_no_row() -> void:
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()
	var smaller_roster := BossRoster.new()
	smaller_roster.entries = [panel.roster.get_entry("warlock")] as Array[BossEntry]
	panel.roster = smaller_roster

	panel.refresh()

	assert_eq(panel.get_rows().size(), 1)
	assert_eq(_name_of(panel.get_rows()[0]), "Warlock")
