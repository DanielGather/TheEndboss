extends MainRealFileTestCase

# Neu, ohne TS-Vorlage: die Abläufe, die der Spieler im Fenster ausprobiert, mit dem echten
# `LocalFileSaveRepository` in einem Temp-Verzeichnis (nie `user://`): Erz geben, schmelzen, das
# Spiel "schließen" und neu starten (der Stand ist noch da), und eine beschädigte Datei (der Dialog
# erscheint, "Neu anfangen" sichert die Datei, ein neuer Charakter beginnt). Jeder "Start" richtet
# `SaveService` und `GameState` wie ein neuer Prozess ein und baut die Hauptszene neu.


func test_the_first_start_without_a_file_begins_a_new_character_and_writes_nothing_yet() -> void:
	start_game()

	assert_true(GameState.has_game())
	assert_false(FileAccess.file_exists(save_path), "ohne Aktion gibt es nichts zu speichern")


func test_the_state_is_still_there_after_closing_and_restarting() -> void:
	var first_main := start_game()
	smelt_copper(first_main)
	assert_true(FileAccess.file_exists(save_path), "nach der Aktion ist gespeichert")
	first_main.free()

	var second_main := start_game()

	var inventory := GameState.save_data.inventory
	assert_eq(inventory["ingot_copper"], 1)
	assert_eq(inventory["raw_ore_copper"], 0)
	assert_eq(GameState.save_data.skills.get_progress(Skills.SkillType.SMELTING).xp, 10)
	var loot_panel := second_main.find_child("LootPanel", true, false)
	assert_eq((loot_panel.get_node("%CountLabel") as Label).text, "1 / 16 Slots belegt")
	var smelting_panel := second_main.find_child("SmeltingPanel", true, false)
	var badge := smelting_panel.get_node("%SkillBadge")
	assert_eq((badge.get_node("%XpDetailLabel") as Label).text, "10 / 50 XP")


func test_a_damaged_file_shows_the_dialog_and_leaves_the_file_alone() -> void:
	write_text(save_path, DAMAGED_TEXT)

	var main := start_game()
	assert_push_error("SAVE_FILE_CORRUPT")

	assert_true((main.get_node("%LoadFailureDialog") as Control).visible)
	assert_false((main.get_node("%GameLayout") as Control).visible)
	assert_eq(FileAccess.get_file_as_string(save_path), DAMAGED_TEXT, "nichts angefasst")


func test_starting_over_sets_the_damaged_file_aside_and_begins_a_new_character() -> void:
	write_text(save_path, DAMAGED_TEXT)
	var main := start_game()
	assert_push_error("SAVE_FILE_CORRUPT")

	(main.get_node("%LoadFailureDialog").get_node("%StartOverButton") as Button).pressed.emit()

	var set_aside_files: Array[String] = []
	for file_name in DirAccess.get_files_at(test_directory):
		if file_name.begins_with("savegame.corrupt-"):
			set_aside_files.append(file_name)
	assert_eq(set_aside_files.size(), 1, "die beschädigte Datei liegt gesichert daneben")
	if set_aside_files.size() == 1:
		var set_aside_text := FileAccess.get_file_as_string(
			test_directory.path_join(set_aside_files[0])
		)
		assert_eq(set_aside_text, DAMAGED_TEXT, "unverändert")
	assert_true(GameState.has_game())
	assert_true((main.get_node("%GameLayout") as Control).visible)
	assert_false((main.get_node("%LoadFailureDialog") as Control).visible)
	assert_ne(FileAccess.get_file_as_string(save_path), DAMAGED_TEXT, "ein neuer Spielstand")


func test_the_new_character_after_starting_over_survives_a_restart() -> void:
	write_text(save_path, DAMAGED_TEXT)
	var main := start_game()
	assert_push_error("SAVE_FILE_CORRUPT")
	(main.get_node("%LoadFailureDialog").get_node("%StartOverButton") as Button).pressed.emit()
	main.free()

	start_game()

	assert_true(GameState.has_game(), "kein zweiter Ladefehler")
	assert_eq(GameState.load_state, GameState.LoadState.LOADED)
