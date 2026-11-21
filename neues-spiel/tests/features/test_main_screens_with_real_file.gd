extends MainRealFileTestCase

# Neu, ohne TS-Vorlage: die Abläufe der Screens aus Phase 6a, so wie der Spieler sie im Fenster
# ausprobiert, mit dem echten `LocalFileSaveRepository` in einem Temp-Verzeichnis (nie `user://`):
# Barren geben, in der Schmiede einen Kupferhut herstellen, ihn ins aktive Raster legen (das
# Raster-UI kommt in 6b, hier macht das `GameState.move_grid_item`), neu starten und im
# Charakter-Screen die Werte sehen; und der Weg Profil -> "Fortschritt zurücksetzen" ->
# Bestätigen -> Neustart ohne Sicherungsdatei (Beschluss 36).
#
# Erwartete Zahlen aus den Configs gerechnet: craft_iron_hat = 3 Kupferbarren, 30 XP (Schmiede-
# Level 2 ab 60 XP); der Kupferhut gibt +5 Leben (Basis 100); Gesamtlevel = Level Schmelzen +
# Level Schmieden = 1 + 1.


func before_each() -> void:
	super.before_each()
	# Die Zahlen zählen sonst hoch (`CountUpLabel`); diese Tests lesen sie gleich nach der Änderung.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func _craft_the_hat(main: MainScreen) -> void:
	find_button(main, "+10 Kupferbarren").pressed.emit()
	find_button(main, "Schmiede").pressed.emit()
	var smithing_panel := main.find_child("SmithingPanel", true, false)
	for entry_node in smithing_panel.get_node("%RecipeList").get_children():
		var entry := entry_node as RecipeListEntry
		if entry.get_recipe_id() == "craft_iron_hat":
			(entry.get_node("%Frame") as Button).pressed.emit()
	(smithing_panel.get_node("%Detail").get_node("%CraftButton") as Button).pressed.emit()


func _storage_instance_ids() -> Array[String]:
	var instance_ids: Array[String] = []
	for grid_entry in GameState.save_data.storage_grid:
		instance_ids.append(grid_entry.instance_id)
	return instance_ids


func test_a_crafted_piece_is_still_there_after_a_restart() -> void:
	var first_main := start_game()

	_craft_the_hat(first_main)

	assert_has(_storage_instance_ids(), "crafted-0")
	first_main.free()
	start_game()
	assert_has(_storage_instance_ids(), "crafted-0")
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 7, "10 - 3 Barren")
	assert_eq(GameState.save_data.skills.smithing.xp, 30)
	assert_eq(GameState.save_data.account_stats.equipment_crafted_count, 1)


func test_the_character_screen_shows_the_equipped_piece_after_a_restart() -> void:
	var first_main := start_game()
	_craft_the_hat(first_main)
	var move := GridMove.create(
		"crafted-0", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)
	assert_true(GameState.move_grid_item(move).is_ok)
	first_main.free()

	var second_main := start_game()
	find_button(second_main, "Charakter").pressed.emit()

	var stat_list := second_main.find_children("*", "StatList", true, false)[0]
	var first_row := stat_list.get_node("%Rows").get_child(0)
	assert_eq((first_row.get_node("%NameLabel") as Label).text, "Leben")
	assert_eq((first_row.get_node("%ValueLabel") as Label).text, "105")
	assert_eq((first_row.get_node("%BonusLabel") as Label).text, "+5")


func test_the_total_level_in_the_header_follows_the_game_across_a_restart() -> void:
	var first_main := start_game()
	assert_eq((first_main.get_node("%TotalLevelLabel") as Label).text, "Gesamtlevel 3")
	first_main.free()

	var second_main := start_game()

	assert_eq((second_main.get_node("%TotalLevelLabel") as Label).text, "Gesamtlevel 3")


func test_resetting_the_progress_needs_the_confirmation() -> void:
	var main := start_game()
	_craft_the_hat(main)
	find_button(main, "Profil").pressed.emit()

	find_button(main, "Fortschritt zurücksetzen").pressed.emit()

	assert_has(_storage_instance_ids(), "crafted-0", "die Frage allein setzt nichts zurück")
	assert_not_null(find_button(main, "Ja, endgültig zurücksetzen"))


func test_resetting_the_progress_survives_a_restart_without_a_backup_file() -> void:
	var first_main := start_game()
	_craft_the_hat(first_main)
	find_button(first_main, "Profil").pressed.emit()
	find_button(first_main, "Fortschritt zurücksetzen").pressed.emit()

	find_button(first_main, "Ja, endgültig zurücksetzen").pressed.emit()

	assert_eq(
		SaveFixture.material_quantities(GameState.save_data.holdings, GameState.game_content), {}
	)
	assert_does_not_have(_storage_instance_ids(), "crafted-0")
	first_main.free()
	var second_main := start_game()
	assert_eq(
		SaveFixture.material_quantities(GameState.save_data.holdings, GameState.game_content), {}
	)
	assert_eq(GameState.save_data.skills.smithing.xp, 0)
	assert_eq(GameState.save_data.account_stats.equipment_crafted_count, 0)
	assert_eq(GameState.save_data.storage_grid.size(), 3, "die drei Starter-Items")
	assert_eq((second_main.get_node("%TotalLevelLabel") as Label).text, "Gesamtlevel 3")
	var files := DirAccess.get_files_at(test_directory)
	assert_eq(Array(files), ["savegame.json"], "keine Sicherung der alten Datei")
