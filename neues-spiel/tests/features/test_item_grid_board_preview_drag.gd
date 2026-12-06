extends ItemGridBoardTestCase

# Zu test_item_grid_board_preview.gd: die Vorschau während des Ziehens. Die Drehung des Items
# (Action `rotate_item`, Beschluss 38) ändert `GridDragData`, und das Raster rechnet die Vorschau
# an der letzten Zeigerposition neu, auch ohne neue Mausbewegung. Die Vorschau verschwindet am Ende
# des Ziehens (`NOTIFICATION_DRAG_END`) und wenn der Zeiger das Raster verlässt. Fremde Daten
# lehnt das Raster ab, und eine Frage ändert nie den Spielstand. Erwartete Werte: siehe
# test_item_grid_board_preview.gd.


func test_the_rotation_of_the_drag_decides_the_cells() -> void:
	# Die Schultern sind 3 x 1; um eine Vierteldrehung gedreht 1 x 3. Zeiger in Zellen (7,5 | 2,5).
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var shoulders_data := drag_data_of(SHOULDERS)
	var pointer := pointer_at(7.5, 2.5)

	var upright := board._can_drop_data(pointer, shoulders_data)
	assert_false(upright, "waagerecht ragt es über den rechten Rand (Spalten 6 bis 8)")
	assert_eq(describe_cells(board.get_preview_cells()), "6,2 7,2")

	shoulders_data.rotation_quarter_turns = 1
	var turned := board._can_drop_data(pointer, shoulders_data)
	assert_true(turned, "senkrecht passt es (Spalte 7, Zeilen 1 bis 3)")
	assert_eq(describe_cells(board.get_preview_cells()), "7,1 7,2 7,3")


func test_turning_while_the_pointer_rests_updates_the_preview() -> void:
	# Ohne neue Mausbewegung ruft Godot `_can_drop_data` nicht noch einmal: Das Raster hört auf
	# `rotation_changed` und rechnet die Vorschau an der letzten Zeigerposition neu.
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var shoulders_data := drag_data_of(SHOULDERS)
	board._can_drop_data(pointer_at(7.5, 2.5), shoulders_data)
	assert_false(board.is_preview_valid())

	shoulders_data.rotate_clockwise()

	assert_true(board.is_preview_valid())
	assert_eq(describe_cells(board.get_preview_cells()), "7,1 7,2 7,3")
	assert_eq(board.get_preview_color(), ui_config.preview_valid_color)


func test_each_turn_updates_the_preview_once_more() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var shoulders_data := drag_data_of(SHOULDERS)
	board._can_drop_data(pointer_at(7.5, 2.5), shoulders_data)

	shoulders_data.rotate_clockwise()
	shoulders_data.rotate_clockwise()

	# Zweimal gedreht ist es wieder waagerecht.
	assert_false(board.is_preview_valid())
	assert_eq(describe_cells(board.get_preview_cells()), "6,2 7,2")


func test_a_grid_the_pointer_has_not_visited_ignores_the_rotation() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var shoulders_data := drag_data_of(SHOULDERS)
	board._can_drop_data(pointer_at(7.5, 2.5), shoulders_data)
	board.clear_preview()

	shoulders_data.rotate_clockwise()

	assert_false(board.has_preview(), "nach dem Verlassen des Rasters bleibt die Vorschau weg")


# Aufräumen


func test_ending_the_drag_clears_the_preview() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	board._can_drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	board.notification(Node.NOTIFICATION_DRAG_END)

	assert_false(board.has_preview())


func test_leaving_the_grid_clears_the_preview() -> void:
	start_with_standard_save()
	var board := build_board_relative_to_the_mouse(false)
	board._can_drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	board.notification(Control.NOTIFICATION_MOUSE_EXIT)

	assert_false(board.has_preview())


func test_a_leave_with_the_pointer_still_inside_keeps_the_preview() -> void:
	# Beim Ziehen über ein Item im Raster wechselt Godot zwischen "betreten" und "verlassen",
	# obwohl der Zeiger im Raster bleibt: Die Vorschau darf dabei nicht flackern.
	start_with_standard_save()
	var board := build_board_relative_to_the_mouse(true)
	board._can_drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	board.notification(Control.NOTIFICATION_MOUSE_EXIT)

	assert_true(board.has_preview())


func test_clearing_removes_the_cells() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	board._can_drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	board.clear_preview()

	assert_eq(board.get_preview_cells().size(), 0)


# Fremde Daten und Zustand


func test_data_that_is_no_drag_of_an_item_is_refused() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_false(board._can_drop_data(pointer_at(1.0, 1.0), "a text"))
	assert_false(board._can_drop_data(pointer_at(1.0, 1.0), {"instance_id": STARTER_HAT}))
	assert_false(board._can_drop_data(pointer_at(1.0, 1.0), null))
	assert_false(board.has_preview())


func test_without_a_game_nothing_is_accepted() -> void:
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var drag_data := GridDragData.create(STARTER_HAT, "gear_head", GridLayouts.GridName.STORAGE, 0)

	assert_false(board._can_drop_data(starter_hat_pointer_at(2, 2), drag_data))
	assert_false(board.has_preview())


func test_asking_changes_nothing_and_saves_nothing() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var state_before := GameState.save_data
	watch_signals(GameState)

	board._can_drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))
	board._can_drop_data(starter_hat_pointer_at(1, 1), drag_data_of(STARTER_HAT))

	assert_same(GameState.save_data, state_before, "der Spielstand bleibt dasselbe Objekt")
	assert_eq(repository.saved_documents.size(), 0, "nichts gespeichert")
	assert_signal_not_emitted(GameState, "grid_changed")
	assert_signal_not_emitted(GameState, "stats_changed")


func test_a_new_drag_replaces_the_one_the_preview_followed_before() -> void:
	# Zwei Ziehen nacheinander über demselben Raster (das erste wurde abgebrochen, ohne dass das
	# Raster das Ende bemerkt hat): Nur die Drehung des neuen Ziehens ändert die Vorschau.
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var old_drag := drag_data_of(SHOULDERS)
	var new_drag := drag_data_of(STARTER_HAT)
	board._can_drop_data(pointer_at(7.5, 2.5), old_drag)
	board._can_drop_data(starter_hat_pointer_at(2, 2), new_drag)

	old_drag.rotate_clockwise()

	assert_eq(describe_cells(board.get_preview_cells()), "2,2 2,3 3,2 3,3", "bleibt beim neuen Hut")
	assert_eq(
		old_drag.rotation_changed.get_connections().size(),
		0,
		"das Raster hört nicht mehr auf das alte Ziehen"
	)
	assert_eq(new_drag.rotation_changed.get_connections().size(), 1, "nur einmal auf das neue")
