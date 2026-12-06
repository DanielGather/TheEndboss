extends UiStateTestCase

# Portiert aus InventoryGrids.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): die
# beiden Raster (aktiv und Lager), daneben das Verbessern-Fenster, darunter Hinweis und
# Fehlermeldung. Die Referenz fängt dort selbst die Zeigerereignisse ab; hier machen das Godots Drag
# & Drop (`ItemGridBoard`, `GridItemView`) und das Verbessern-Fenster (`UpgradePanel`), und diese
# Komposition hält nur, was dazwischen liegt: die Wahl per Rechtsklick (Beschluss 39) geht an beide
# Raster und das Verbessern-Fenster, ein abgelehntes Verschieben erscheint als Meldung ("Verschieben
# fehlgeschlagen: ..."), die das nächste gültige Verschieben wegnimmt. Der Hinweis nennt die Taste
# zum Drehen aus der InputMap. Titel und Texte kommen aus der `InventoryGridUiConfig`.
#
# Erwartete Werte (aus der Config, von Hand): Standard-Spielstand wie in `ItemGridBoardTestCase`
# (hat-1 im aktiven Raster, Starter-Items und shoulders-1 im Lager), gear_head 2 x 2. Dazu der
# Warlock-Helm helm-1 im Lager (9 Leben, Stufe 1 für 2 Eisenbarren): Nur Boss-Beute hat noch
# Upgrade-Schritte.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const HAT: String = "hat-1"
const SHOULDERS: String = "shoulders-1"
const STARTER_HAT: String = "starter-0-gear_head"
const SET_HELM: String = "helm-1"


func _start_with_standard_save() -> void:
	var base := new_character_with_inventory({"ingot_copper": 9, "ingot_iron": 9})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(SHOULDERS, "gear_shoulders", 6, 0, 0))
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "gear_head", 0, 0, 0)]
	start_game_with(
		SaveFixture.with_gear_piece(
			base.with_active_grid(active).with_storage_grid(storage),
			SET_HELM,
			"warlock_helm",
			SaveFixture.hat_values(),
			false,
			game_content
		)
	)


func _build_grids() -> InventoryGrids:
	return add_child_autofree(GridsScene.instantiate()) as InventoryGrids


func _right_click() -> InputEventMouseButton:
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_RIGHT
	mouse_event.pressed = true
	return mouse_event


## Das Item (`GridItemView`) mit dieser Instanz in einem der beiden Raster.
func _view_of(grids: InventoryGrids, instance_id: String) -> GridItemView:
	for view in grids.find_children("*", "GridItemView", true, false):
		if (view as GridItemView).instance_id == instance_id:
			return view as GridItemView
	return null


func _select_with_a_right_click(grids: InventoryGrids, instance_id: String) -> void:
	_view_of(grids, instance_id)._gui_input(_right_click())


func _upgrade_panel_name(grids: InventoryGrids) -> String:
	return (grids.get_node("%UpgradePanel").get_node("%NameLabel") as Label).text


func _error_label(grids: InventoryGrids) -> Label:
	return grids.get_node("%ErrorLabel") as Label


# Aufbau


func test_the_grids_are_the_active_grid_and_the_storage() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	assert_eq(
		(grids.get_node("%ActiveBoard") as ItemGridBoard).grid_name, GridLayouts.GridName.ACTIVE
	)
	assert_eq(
		(grids.get_node("%StorageBoard") as ItemGridBoard).grid_name, GridLayouts.GridName.STORAGE
	)


func test_the_fixed_windows_have_title_and_grey_addition() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	var active_window := grids.get_node("%ActivePanel") as InventoryWindow
	var storage_window := grids.get_node("%StoragePanel") as InventoryWindow
	assert_eq(active_window.get_title(), "Aktives Raster")
	assert_eq(active_window.get_location_text(), "· zählt für Werte")
	assert_eq(storage_window.get_title(), "Lager")
	assert_eq(storage_window.get_location_text(), "· 12×12")


func test_the_hint_names_the_key_from_the_input_map() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	assert_eq(
		(grids.get_node("%HintLabel") as Label).text,
		"Item ziehen, um es zu verschieben. Beim Ziehen mit R drehen. Mit F spiegeln."
	)


func test_there_is_no_error_message_at_first() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	assert_false(_error_label(grids).visible)


func test_the_upgrade_panel_is_next_to_the_grids_and_asks_for_a_choice() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	var upgrade_panel := grids.get_node("%UpgradePanel") as UpgradePanel
	assert_true((upgrade_panel.get_node("%NoSelectionLabel") as Control).visible)


func test_before_the_game_is_loaded_the_grids_do_not_fail() -> void:
	var grids := _build_grids()

	assert_eq(grids.find_children("*", "GridItemView", true, false).size(), 0)


# Wahl per Rechtsklick (Beschluss 39)


func test_a_right_click_on_an_item_shows_it_in_the_upgrade_panel() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	_select_with_a_right_click(grids, HAT)

	assert_eq(_upgrade_panel_name(grids), "Helm")


func test_a_right_click_marks_the_item_in_its_grid() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	_select_with_a_right_click(grids, SHOULDERS)

	assert_true(_view_of(grids, SHOULDERS).is_selected())
	assert_false(_view_of(grids, HAT).is_selected(), "nur dieses Item")
	assert_false(_view_of(grids, STARTER_HAT).is_selected())


func test_a_second_right_click_moves_the_choice() -> void:
	_start_with_standard_save()
	var grids := _build_grids()
	_select_with_a_right_click(grids, HAT)

	_select_with_a_right_click(grids, SHOULDERS)

	assert_false(_view_of(grids, HAT).is_selected())
	assert_true(_view_of(grids, SHOULDERS).is_selected())
	assert_eq(_upgrade_panel_name(grids), "Schulterplatten")


func test_the_choice_follows_the_item_into_the_other_grid() -> void:
	_start_with_standard_save()
	var grids := _build_grids()
	_select_with_a_right_click(grids, HAT)
	var move := GridMove.create(HAT, GridLayouts.GridName.STORAGE, GridPlacement.create(6, 4, 0))

	var outcome := GameState.move_grid_item(move)

	assert_true(outcome.is_ok, outcome.message)
	assert_true(_view_of(grids, HAT).is_selected(), "es bleibt gewählt")
	assert_eq(_upgrade_panel_name(grids), "Helm")


func test_upgrading_keeps_the_choice() -> void:
	_start_with_standard_save()
	var grids := _build_grids()
	_select_with_a_right_click(grids, SET_HELM)

	var outcome := GameState.upgrade_item(SET_HELM)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(GameState.save_data.item_upgrades, {SET_HELM: 1} as Dictionary[String, int])
	assert_true(_view_of(grids, SET_HELM).is_selected())
	assert_eq(_upgrade_panel_name(grids), "Warlock-Helm")


# Meldung bei einem abgelehnten Verschieben


func test_a_rejected_move_shows_its_reason() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	(grids.get_node("%ActiveBoard") as ItemGridBoard).move_rejected.emit(
		"Das Item überlappt ein anderes Item."
	)

	assert_true(_error_label(grids).visible)
	assert_eq(
		_error_label(grids).text, "Verschieben fehlgeschlagen: Das Item überlappt ein anderes Item."
	)


func test_a_rejected_move_of_the_storage_shows_its_reason_too() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	(grids.get_node("%StorageBoard") as ItemGridBoard).move_rejected.emit("Grund")

	assert_eq(_error_label(grids).text, "Verschieben fehlgeschlagen: Grund")


func test_the_message_is_red() -> void:
	_start_with_standard_save()
	var grids := _build_grids()

	assert_eq(_error_label(grids).theme_type_variation, &"DangerLabel")


func test_a_valid_move_takes_the_message_away() -> void:
	_start_with_standard_save()
	var grids := _build_grids()
	(grids.get_node("%ActiveBoard") as ItemGridBoard).move_rejected.emit("Grund")
	var move := GridMove.create(
		STARTER_HAT, GridLayouts.GridName.ACTIVE, GridPlacement.create(2, 2, 0)
	)

	GameState.move_grid_item(move)

	assert_false(_error_label(grids).visible)


func test_a_real_refused_drop_shows_the_message_of_the_domain() -> void:
	# Das Starter-Item auf den Helm (aktives Raster, Zellen 0,0 bis 1,1) legen.
	_start_with_standard_save()
	var grids := _build_grids()
	var active_board := grids.get_node("%ActiveBoard") as ItemGridBoard
	var drag_data := GridDragData.create(STARTER_HAT, "gear_head", GridLayouts.GridName.STORAGE, 0)
	var pointer := Vector2(2, 2) + Vector2(2, 2) * 44.0

	active_board._drop_data(pointer, drag_data)

	assert_eq(
		_error_label(grids).text, "Verschieben fehlgeschlagen: Das Item überlappt ein anderes Item."
	)


# Wahl, wenn das Item verschwindet


func test_a_choice_that_left_both_grids_is_dropped() -> void:
	_start_with_standard_save()
	var grids := _build_grids()
	_select_with_a_right_click(grids, HAT)
	var no_items: Array[GridItemEntry] = []
	GameState.save_data = GameState.save_data.with_active_grid(no_items)

	GameState.grid_changed.emit()

	assert_true((grids.get_node("%UpgradePanel").get_node("%NoSelectionLabel") as Control).visible)


func test_a_dropped_choice_does_not_come_back_with_the_item() -> void:
	_start_with_standard_save()
	var grids := _build_grids()
	_select_with_a_right_click(grids, HAT)
	var save_with_hat := GameState.save_data
	var no_items: Array[GridItemEntry] = []
	GameState.save_data = save_with_hat.with_active_grid(no_items)
	GameState.grid_changed.emit()

	GameState.save_data = save_with_hat
	GameState.grid_changed.emit()

	assert_false(_view_of(grids, HAT).is_selected(), "die Wahl ist weg, nicht nur versteckt")
	assert_true((grids.get_node("%UpgradePanel").get_node("%NoSelectionLabel") as Control).visible)


func test_the_hint_follows_a_changed_key_binding() -> void:
	# Die Taste steht nicht fest im Text: Wer `rotate_item` umbelegt, ändert den Hinweis mit.
	_start_with_standard_save()
	var original_events := InputMap.action_get_events(&"rotate_item")
	InputMap.action_erase_events(&"rotate_item")
	var key_event := InputEventKey.new()
	key_event.physical_keycode = KEY_Q
	InputMap.action_add_event(&"rotate_item", key_event)

	var grids := _build_grids()

	assert_eq(
		(grids.get_node("%HintLabel") as Label).text,
		"Item ziehen, um es zu verschieben. Beim Ziehen mit Q drehen. Mit F spiegeln."
	)
	InputMap.action_erase_events(&"rotate_item")
	for original_event in original_events:
		InputMap.action_add_event(&"rotate_item", original_event)
