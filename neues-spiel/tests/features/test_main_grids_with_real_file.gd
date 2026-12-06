extends MainRealFileTestCase

# Neu, ohne TS-Vorlage: die Abläufe der Raster-UI aus Phase 6b, so wie der Spieler sie im Fenster
# ausprobiert, mit dem echten `LocalFileSaveRepository` in einem Temp-Verzeichnis (nie `user://`):
# einen Warlock-Helm ins Lager bekommen, ihn im Charakter-Screen ins aktive Raster ziehen (das
# Loslassen ist `_drop_data` des Rasters, wie Godot es aufruft), per Rechtsklick wählen, im
# Verbessern-Fenster auf "Verbessern" drücken, das Spiel schließen, neu starten: Raster, Stufe und
# Werte sind wieder da,
# und die Datei ist die einzige im Ordner. Dazu ein ungültiges Ablegen, das nichts ändert und
# nichts schreibt.
#
# Ausrüstung wird nicht mehr hergestellt (sie fällt im Dungeon oder beim Boss): Der Helm kommt über
# den Debug-Item-Geber ins Lager (`GameState.add_debug_equipment_to_storage`, Instanz `debug-0`).
# Der Geber würfelt seine Werte wie Beute des Warlock auf Stufe 1 (Tier-Fenster T5 bis T4,
# `warlock_gear_source.tres`); damit die Zahlen feststehen, bekommt der Helm danach
# `SaveFixture.hat_values` (Grundwert Leben T6 mit Wurf 0: 6 * 1,5 = 9 Leben).
#
# Erwartete Zahlen aus den Configs gerechnet: Nur Boss-Beute hat Upgrade-Schritte; Stufe 1 des
# Warlock-Helms = +5 % für 2 Eisenbarren. Der Helm gibt +9 Leben (Basis 100, also 109), auf Stufe 1
# 9 * 1,05 = 9,45 und insgesamt 109.45 (die Werteübersicht zeigt zwei Nachkommastellen mit Punkt).
# Aktives Raster 4 x 6; der Helm (2 x 2) liegt im Lager auf der ersten freien Stelle und wird bei
# Spalte 0, Zeile 0 abgelegt: Der Zeiger hängt mit der Mitte am Zeiger, also an der Ecke
# (2 + 44, 2 + 44) Pixel des Rasters (Rahmen 2 px, Zelle 44 px).

const HAT: String = "debug-0"
const ITEM_ID: String = "warlock_helm"
## Der Zeiger, bei dem ein 2 x 2 großes Item mit der oberen linken Zelle bei 0,0 liegt.
const POINTER_FOR_THE_TOP_LEFT_CELL: Vector2 = Vector2(46, 46)


func before_each() -> void:
	super.before_each()
	# Die Zahlen zählen sonst hoch (`CountUpLabel`); diese Tests lesen sie gleich nach der Änderung.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


## Zehn Eisenbarren (für das Verbessern) und ein Warlock-Helm im Lager.
func _give_the_hat(main: MainScreen) -> void:
	find_button(main, "+10 Eisenbarren").pressed.emit()
	var given := GameState.add_debug_equipment_to_storage(ITEM_ID)
	assert_true(given.is_ok, "%s: %s" % [given.code, given.message])
	var rolled := GameState.save_data.meta_progression.gear.get_affixes(HAT)
	assert_not_null(rolled, "der Geber gibt kein Stück ohne gewürfelte Werte")
	if rolled == null:
		return
	assert_eq(rolled.origin_id, "warlock")
	for rolled_affix in rolled.get_all():
		assert_between(rolled_affix.tier, 4, 5, str(rolled_affix.affix_id))
	# Feste Werte für die Zahlen der Tests; der nächste Schritt (Ablegen) speichert sie.
	GameState.save_data = SaveFixture.with_affixes(
		GameState.save_data, HAT, SaveFixture.hat_values()
	)


func _board(main: MainScreen, grid_name: GridLayouts.GridName) -> ItemGridBoard:
	for board in main.find_children("*", "ItemGridBoard", true, false):
		if (board as ItemGridBoard).grid_name == grid_name:
			return board as ItemGridBoard
	fail_test("Kein Raster %d" % grid_name)
	return null


func _view_of_the_hat(main: MainScreen, grid_name: GridLayouts.GridName) -> GridItemView:
	for view in _board(main, grid_name).find_children("*", "GridItemView", true, false):
		if (view as GridItemView).instance_id == HAT:
			return view as GridItemView
	return null


func _drop_the_hat_into_the_active_grid(main: MainScreen) -> void:
	var drag_data := GridDragData.create(HAT, ITEM_ID, GridLayouts.GridName.STORAGE, 0)
	_board(main, GridLayouts.GridName.ACTIVE)._drop_data(POINTER_FOR_THE_TOP_LEFT_CELL, drag_data)


func _right_click_the_hat(main: MainScreen) -> void:
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	_view_of_the_hat(main, GridLayouts.GridName.ACTIVE)._gui_input(right_click)


func _first_stat_value(main: MainScreen) -> String:
	var stat_list := main.find_children("*", "StatList", true, false)[0]
	return (stat_list.get_node("%Rows").get_child(0).get_node("%ValueLabel") as Label).text


func test_a_dragged_item_is_still_in_the_active_grid_after_a_restart() -> void:
	var first_main := start_game()
	_give_the_hat(first_main)
	find_button(first_main, "Charakter").pressed.emit()

	_drop_the_hat_into_the_active_grid(first_main)

	assert_eq(_first_stat_value(first_main), "109", "die Werte ändern sich sofort")
	first_main.free()
	var second_main := start_game()
	var restored := GameState.save_data.active_grid
	assert_eq(restored.size(), 1)
	assert_eq(restored[0].instance_id, HAT)
	assert_eq(restored[0].get_position(), Vector2i(0, 0))
	for storage_entry in GameState.save_data.storage_grid:
		assert_ne(storage_entry.instance_id, HAT, "es liegt nicht mehr im Lager")
	find_button(second_main, "Charakter").pressed.emit()
	assert_eq(_first_stat_value(second_main), "109", "die gewürfelten Werte sind wieder da")
	assert_eq(
		GameState.save_data.meta_progression.gear.get_affixes(HAT).to_dict(),
		SaveFixture.hat_values().to_dict()
	)
	assert_not_null(_view_of_the_hat(second_main, GridLayouts.GridName.ACTIVE))


func test_a_rotated_item_keeps_its_rotation_across_a_restart() -> void:
	var first_main := start_game()
	_give_the_hat(first_main)
	find_button(first_main, "Charakter").pressed.emit()
	var drag_data := GridDragData.create(HAT, ITEM_ID, GridLayouts.GridName.STORAGE, 0)
	drag_data.rotate_clockwise()

	_board(first_main, GridLayouts.GridName.ACTIVE)._drop_data(
		POINTER_FOR_THE_TOP_LEFT_CELL, drag_data
	)

	first_main.free()
	start_game()
	assert_eq(GameState.save_data.active_grid[0].rotation_quarter_turns, 1)


func test_an_upgrade_through_the_panel_is_still_there_after_a_restart() -> void:
	var first_main := start_game()
	_give_the_hat(first_main)
	find_button(first_main, "Charakter").pressed.emit()
	_drop_the_hat_into_the_active_grid(first_main)
	_right_click_the_hat(first_main)

	find_button(first_main, "Verbessern").pressed.emit()

	assert_eq(GameState.save_data.item_upgrades, {HAT: 1})
	assert_eq(_first_stat_value(first_main), "109.45", "100 + 9 * 1,05 Leben")
	first_main.free()
	var second_main := start_game()
	assert_eq(GameState.save_data.item_upgrades, {HAT: 1})
	assert_eq(GameState.save_data.holdings.count_of("ingot_iron"), 8, "10 - 2 (Stufe 1)")
	find_button(second_main, "Charakter").pressed.emit()
	assert_eq(_first_stat_value(second_main), "109.45")
	var badge := (
		_view_of_the_hat(second_main, GridLayouts.GridName.ACTIVE).get_node("%UpgradeBadge")
		as Label
	)
	assert_eq(badge.text, "+1")


func test_an_invalid_drop_changes_neither_the_game_nor_the_file() -> void:
	var first_main := start_game()
	_give_the_hat(first_main)
	find_button(first_main, "Charakter").pressed.emit()
	_drop_the_hat_into_the_active_grid(first_main)
	var saved_text_before := FileAccess.get_file_as_string(save_path)
	# Ein Starter-Item auf den Helm (0,0 bis 1,1) legen.
	var starter_data := GridDragData.create(
		"starter-0-gear_head", "gear_head", GridLayouts.GridName.STORAGE, 0
	)

	_board(first_main, GridLayouts.GridName.ACTIVE)._drop_data(
		POINTER_FOR_THE_TOP_LEFT_CELL, starter_data
	)

	assert_eq(FileAccess.get_file_as_string(save_path), saved_text_before, "die Datei ist gleich")
	assert_eq(GameState.save_data.active_grid.size(), 1)


func test_the_save_directory_holds_only_the_save_file_after_the_flow() -> void:
	var first_main := start_game()
	_give_the_hat(first_main)
	find_button(first_main, "Charakter").pressed.emit()
	_drop_the_hat_into_the_active_grid(first_main)
	_right_click_the_hat(first_main)
	find_button(first_main, "Verbessern").pressed.emit()
	first_main.free()
	start_game()

	assert_eq(Array(DirAccess.get_files_at(test_directory)), ["savegame.json"])
