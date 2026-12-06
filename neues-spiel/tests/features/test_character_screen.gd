extends UiStateTestCase

# Portiert aus CharacterScreen.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): der
# Charakter-Screen ist eine Spalte aus der Werteübersicht (`StatList`) und darunter den
# Ausrüstungsrastern (`InventoryGrids`, seit Phase 6b). Laden und Ladefehler zeigt die
# Werteübersicht selbst ("noch nicht geladen"), der Screen hat keinen eigenen Zustand. Die Werte
# ändern sich sofort, wenn ein Item ins aktive Raster oder heraus verschoben oder verbessert wird
# (Signal `stats_changed`, Regel 9): Die Tests legen ein Item mit `_drop_data` am Raster ab, wie
# Godots Drag & Drop es beim Loslassen tut.
#
# Erwartete Werte (aus den Configs, von Hand): Basis Leben 100. Der Helm starter-0-gear_head
# (Lager, Spalte 0, Zeile 0, 2 x 2 Zellen) trägt `SaveFixture.hat_values`: Grundwert Leben T6 mit
# Wurf 0 = 6 * 1,5 = 9 Leben. Der Warlock-Helm helm-1 trägt dieselben Werte und hat (anders als die
# neutralen Teile) Upgrade-Schritte: Stufe 1 = +5 % für 2 Eisenbarren (9,45 Leben). Aktives Raster
# 4 x 6, Lager 12 x 12.

const CharacterScreenScene = preload("res://src/features/character/character_screen.tscn")
const PASSIVE_TREE_SCENE_PATH = "res://src/features/passive_tree/passive_tree_screen.tscn"
const STARTER_HAT: String = "starter-0-gear_head"
## Ein Set-Teil (Warlock-Helm): Nur Boss-Beute hat noch Upgrade-Schritte.
const SET_HELM: String = "helm-1"


func before_each() -> void:
	super.before_each()
	# Die Zahlen zählen sonst hoch (`CountUpLabel`); diese Tests lesen sie gleich nach der Änderung.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func _build_screen() -> Control:
	return add_child_autofree(CharacterScreenScene.instantiate()) as Control


func test_the_screen_shows_the_level_first_and_then_the_stat_list() -> void:
	# Seit 15.11.2026 steht das Charakter-Level über den Werten (`CharacterLevelPanel`); seit
	# PRD GUI-Untermenüs P1 beide in der linken Spalte (Figur).
	var screen := _build_screen()

	var figure_column := screen.get_node("%FigureColumn")
	var stat_list := screen.get_node("%StatList")
	assert_true(stat_list is StatList)
	assert_eq(stat_list.get_parent(), figure_column)
	assert_eq(screen.get_node("%CharacterLevelPanel").get_parent(), figure_column)
	assert_eq(screen.get_node("%CharacterLevelPanel").get_index(), 0)
	assert_eq(stat_list.get_index(), 1)


func test_the_grids_stand_in_their_own_column_beside_the_figure() -> void:
	# PRD GUI-Untermenüs P1: Die Raster beginnen oben rechts, nicht mehr unter den Werten.
	var screen := _build_screen()

	var grid_host := screen.get_node("%GridHost") as Control
	assert_eq(grid_host.get_child_count(), 1, "die Raster sitzen auf dem Platz aus 6a")
	assert_true(grid_host.get_child(0) is InventoryGrids)
	var columns := screen.get_node("%Columns") as HBoxContainer
	assert_eq(grid_host.get_parent(), columns)
	assert_gt(grid_host.get_index(), screen.get_node("%FigureColumn").get_index(), "rechts")


func test_the_reset_stands_last_in_its_own_section() -> void:
	# Die gefährliche Aktion steht nicht mehr oben unter dem Level (G2), sondern am Ende links.
	var screen := _build_screen()

	var figure_column := screen.get_node("%FigureColumn")
	var reset_panel := screen.get_node("%ResetPanel") as TitledPanel
	assert_eq(reset_panel.get_parent(), figure_column)
	assert_eq(reset_panel.get_index(), figure_column.get_child_count() - 1, "ganz unten")
	assert_eq(reset_panel.title, "Zurücksetzen")
	assert_eq(screen.find_children("*", "ResetProgressButton", true, false).size(), 1)
	assert_true(reset_panel.is_ancestor_of(screen.get_node("%CharacterLevelResetButton")))


func test_the_passive_tree_button_asks_main_for_the_passive_tree() -> void:
	start_game_with(new_character_with_inventory({}))
	var screen := _build_screen()
	watch_signals(screen)

	var level_panel := screen.get_node("%CharacterLevelPanel")
	(level_panel.get_node("%PassiveTreeButton") as Button).pressed.emit()

	assert_signal_emitted_with_parameters(
		screen, "fullscreen_scene_requested", [preload(PASSIVE_TREE_SCENE_PATH)]
	)


func test_the_encyclopedia_button_stands_in_the_head_row() -> void:
	var screen := _build_screen()

	var head := screen.get_node("%Head")
	assert_eq(head.get_index(), 0, "Kopfzeile oben")
	assert_true(head.is_ancestor_of(screen.get_node("%EncyclopediaButton")))


func test_the_screen_has_both_grids() -> void:
	var screen := _build_screen()

	var boards := screen.find_children("*", "ItemGridBoard", true, false)
	assert_eq(boards.size(), 2)
	assert_eq((boards[0] as ItemGridBoard).grid_name, GridLayouts.GridName.ACTIVE)
	assert_eq((boards[1] as ItemGridBoard).grid_name, GridLayouts.GridName.STORAGE)


func test_the_stats_follow_the_game_through_the_screen() -> void:
	var screen := _build_screen()

	start_game_with(new_character_with_inventory({}))

	var first_row := screen.get_node("%StatList").get_node("%Rows").get_child(0)
	assert_eq((first_row.get_node("%ValueLabel") as Label).text, "100")


func test_before_the_game_is_loaded_the_stat_list_says_so() -> void:
	var screen := _build_screen()

	assert_true((screen.get_node("%StatList").get_node("%NotLoadedLabel") as Label).visible)


# Werte und Raster gehören zusammen (Regel 9)


func _active_board(screen: Control) -> ItemGridBoard:
	return screen.find_children("*", "ItemGridBoard", true, false)[0] as ItemGridBoard


func _storage_board(screen: Control) -> ItemGridBoard:
	return screen.find_children("*", "ItemGridBoard", true, false)[1] as ItemGridBoard


## Ein neuer Charakter, dessen Starter-Helm gewürfelte Werte trägt (9 Leben, siehe oben).
func _character_with_rolled_hat(inventory: Dictionary[String, int] = {}) -> SaveData:
	return SaveFixture.with_affixes(
		new_character_with_inventory(inventory), STARTER_HAT, SaveFixture.hat_values()
	)


func _max_hp_text(screen: Control) -> String:
	var first_row := screen.get_node("%StatList").get_node("%Rows").get_child(0)
	return (first_row.get_node("%ValueLabel") as Label).text


## Legt dieses Starter-Item aus dem Lager bei (column, row) ins aktive Raster, so wie Godot beim
## Loslassen: `_drop_data` am aktiven Raster mit den Daten des Ziehens.
func _drop_into_the_active_grid(
	screen: Control, instance_id: String, column: int, row: int, item_id: String = "gear_head"
) -> void:
	var drag_data := GridDragData.create(instance_id, item_id, GridLayouts.GridName.STORAGE, 0)
	var pointer := Vector2(2, 2) + Vector2(column + 1, row + 1) * 44.0
	_active_board(screen)._drop_data(pointer, drag_data)


func test_dropping_an_item_into_the_active_grid_raises_the_value_at_once() -> void:
	var screen := _build_screen()
	start_game_with(_character_with_rolled_hat())
	assert_eq(_max_hp_text(screen), "100", "ohne Ausrüstung die Basis")

	_drop_into_the_active_grid(screen, STARTER_HAT, 0, 0)

	assert_eq(_max_hp_text(screen), "109", "der Helm gibt +9 Leben")


func test_dropping_it_back_into_the_storage_lowers_the_value_at_once() -> void:
	var screen := _build_screen()
	start_game_with(_character_with_rolled_hat())
	_drop_into_the_active_grid(screen, STARTER_HAT, 0, 0)
	var hat_data := GridDragData.create(STARTER_HAT, "gear_head", GridLayouts.GridName.ACTIVE, 0)

	_storage_board(screen)._drop_data(Vector2(2, 2) + Vector2(7, 5) * 44.0, hat_data)

	assert_eq(_max_hp_text(screen), "100")


func test_a_refused_drop_leaves_the_value_alone() -> void:
	var screen := _build_screen()
	start_game_with(_character_with_rolled_hat())
	_drop_into_the_active_grid(screen, STARTER_HAT, 0, 0)

	# Die Handschuhe auf den Hut (aktives Raster 0,0 bis 1,1): überlappt, abgelehnt.
	var gloves_data := GridDragData.create(
		"starter-1-gear_hands", "gear_hands", GridLayouts.GridName.STORAGE, 0
	)
	_active_board(screen)._drop_data(Vector2(2, 2) + Vector2(1, 1) * 44.0, gloves_data)

	assert_eq(_max_hp_text(screen), "109")


func test_upgrading_an_equipped_item_raises_the_value_at_once() -> void:
	var screen := _build_screen()
	start_game_with(
		SaveFixture.with_gear_piece(
			new_character_with_inventory({"ingot_iron": 5}),
			SET_HELM,
			"warlock_helm",
			SaveFixture.hat_values(),
			false,
			game_content
		)
	)
	_drop_into_the_active_grid(screen, SET_HELM, 0, 0, "warlock_helm")
	assert_eq(_max_hp_text(screen), "109", "100 + 9 Leben des Warlock-Helms")

	var outcome := GameState.upgrade_item(SET_HELM)

	assert_true(outcome.is_ok, outcome.message)
	# 100 + 9 * 1,05 Leben, angezeigt mit zwei Nachkommastellen.
	assert_eq(_max_hp_text(screen), "109.45")


func test_the_grid_panels_wrap_so_the_page_fits_a_narrow_screen() -> void:
	# Fehler 03.12.: Aktives Raster, Lager und Verbessern standen fest nebeneinander; bei 130 % auf
	# 1650 Pixeln war die Seite breiter als der Bildschirm. Sie rücken jetzt in die nächste Zeile,
	# die Raster brauchen also nur so viel Breite wie ihr breitestes Feld.
	var screen := _build_screen()
	await wait_process_frames(2)

	var row := screen.find_child("InventoryGrids", true, false).get_node("Row") as Container
	var widest := 0.0
	for panel: Control in row.get_children():
		widest = maxf(widest, panel.get_combined_minimum_size().x)
	assert_lte(row.get_combined_minimum_size().x, widest)
