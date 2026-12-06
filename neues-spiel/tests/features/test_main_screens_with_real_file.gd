extends MainRealFileTestCase

# Neu, ohne TS-Vorlage: die Abläufe der Screens aus Phase 6a, so wie der Spieler sie im Fenster
# ausprobiert, mit dem echten `LocalFileSaveRepository` in einem Temp-Verzeichnis (nie `user://`):
# Barren geben, beim Juwelier eine Fassung herstellen, neu starten und sie wiederfinden; einen
# Helm ins aktive Raster legen (das Raster-UI kommt in 6b, hier macht das
# `GameState.move_grid_item`), neu starten und im Charakter-Screen die Werte sehen; und der Weg
# Profil -> "Fortschritt zurücksetzen" -> Bestätigen -> Neustart ohne Sicherungsdatei
# (Beschluss 36). Ausrüstung wird nicht mehr hergestellt (sie fällt im Dungeon): Der Hut kommt über
# den Debug-Item-Geber ins Lager (`GameState.add_debug_equipment_to_storage`, Instanz `debug-0`).
#
# Erwartete Zahlen aus den Configs gerechnet: craft_copper_setting_frame = 10 Kupferbarren, ohne XP;
# der Helm gibt mit `SaveFixture.hat_values` +9 Leben (Basis 100). Ein Gesamtlevel zeigt die
# Kopfzeile nicht mehr (die Stationen haben seit dem 06.12.2026 kein Level).


func before_each() -> void:
	super.before_each()
	# Die Zahlen zählen sonst hoch (`CountUpLabel`); diese Tests lesen sie gleich nach der Änderung.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func _craft_the_frame(main: MainScreen) -> void:
	find_button(main, "+10 Kupferbarren").pressed.emit()
	find_button(main, "Juwelier").pressed.emit()
	var jewelcrafting_panel := main.find_child("JewelcraftingPanel", true, false)
	for entry_node in jewelcrafting_panel.get_node("%RecipeList").get_children():
		var entry := entry_node as RecipeListEntry
		if entry != null and entry.get_recipe_id() == "craft_copper_setting_frame":
			(entry.get_node("%Frame") as Button).pressed.emit()
	(jewelcrafting_panel.get_node("%Detail").get_node("%CraftButton") as Button).pressed.emit()


func _storage_instance_ids() -> Array[String]:
	var instance_ids: Array[String] = []
	for grid_entry in GameState.save_data.storage_grid:
		instance_ids.append(grid_entry.instance_id)
	return instance_ids


func test_a_crafted_piece_is_still_there_after_a_restart() -> void:
	var first_main := start_game()

	_craft_the_frame(first_main)

	assert_has(_storage_instance_ids(), "crafted-0")
	first_main.free()
	start_game()
	assert_has(_storage_instance_ids(), "crafted-0")
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 0, "10 - 10 Barren")
	assert_eq(GameState.save_data.skills.jewelcrafting.xp, 0, "keine Juwelier-XP mehr")
	assert_eq(GameState.save_data.account_stats.equipment_crafted_count, 1)


func test_the_character_screen_shows_the_equipped_piece_after_a_restart() -> void:
	var first_main := start_game()
	var given := GameState.add_debug_equipment_to_storage("gear_head")
	assert_true(given.is_ok, "%s: %s" % [given.code, given.message])
	# Der Geber würfelt die Werte wie ein Fund der Krypta auf Stufe 1 (nur T6). Damit die Zahlen
	# feststehen, bekommt der Helm danach `SaveFixture.hat_values` (Grundwert Leben T6 mit Wurf 0:
	# 6 * 1,5 = 9 Leben); das Verschieben speichert sie.
	var rolled := GameState.save_data.meta_progression.gear.get_affixes("debug-0")
	assert_not_null(rolled, "der Geber gibt kein Stück ohne gewürfelte Werte")
	if rolled == null:
		return
	assert_eq(rolled.origin_id, "crypt")
	for rolled_affix in rolled.get_all():
		assert_eq(rolled_affix.tier, 6, str(rolled_affix.affix_id))
	GameState.save_data = SaveFixture.with_affixes(
		GameState.save_data, "debug-0", SaveFixture.hat_values()
	)
	var move := GridMove.create(
		"debug-0", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)
	assert_true(GameState.move_grid_item(move).is_ok)
	first_main.free()

	var second_main := start_game()
	find_button(second_main, "Charakter").pressed.emit()

	var stat_list := second_main.find_children("*", "StatList", true, false)[0]
	var first_row := stat_list.get_node("%Rows").get_child(0)
	assert_eq((first_row.get_node("%NameLabel") as Label).text, "Leben")
	assert_eq((first_row.get_node("%ValueLabel") as Label).text, "109")
	assert_eq((first_row.get_node("%BonusLabel") as Label).text, "+9")


func test_resetting_the_progress_needs_the_confirmation() -> void:
	var main := start_game()
	_craft_the_frame(main)
	find_button(main, "Profil").pressed.emit()

	find_button(main, "Fortschritt zurücksetzen").pressed.emit()

	assert_has(_storage_instance_ids(), "crafted-0", "die Frage allein setzt nichts zurück")
	assert_not_null(find_button(main, "Ja, endgültig zurücksetzen"))


func test_resetting_the_progress_survives_a_restart_without_a_backup_file() -> void:
	var first_main := start_game()
	_craft_the_frame(first_main)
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
	assert_eq(GameState.save_data.skills.jewelcrafting.xp, 0)
	assert_eq(GameState.save_data.account_stats.equipment_crafted_count, 0)
	assert_eq(GameState.save_data.storage_grid.size(), 3, "die drei Starter-Items")
	assert_null(second_main.get_node_or_null("%TotalLevelLabel"))
	var files := DirAccess.get_files_at(test_directory)
	assert_eq(Array(files), ["savegame.json"], "keine Sicherung der alten Datei")
