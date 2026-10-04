extends ItemGridBoardTestCase

# Zu test_item_grid_board.gd: die Wahl eines Items per Rechtsklick (Action `select_item`, Beschluss
# 39). Das Raster merkt sich die gewählte Instanz (Zustand der Oberfläche, kein Spielzustand),
# markiert nur dieses Item und behält die Wahl über ein `refresh()`; der Rechtsklick auf ein Item
# wird als `item_selected` nach oben gemeldet, damit das Verbessern-Fenster es zeigt.


func test_the_chosen_item_has_the_selected_frame() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.STORAGE)

	board.set_selected_instance_id(SHOULDERS)

	assert_true(view_of(board, SHOULDERS).is_selected())
	assert_false(view_of(board, STARTER_HAT).is_selected(), "nur dieses Item")


func test_choosing_another_item_moves_the_frame() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.STORAGE)
	board.set_selected_instance_id(SHOULDERS)

	board.set_selected_instance_id(STARTER_HAT)

	assert_false(view_of(board, SHOULDERS).is_selected())
	assert_true(view_of(board, STARTER_HAT).is_selected())


func test_the_choice_survives_a_refresh() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.STORAGE)
	board.set_selected_instance_id(SHOULDERS)

	board.refresh()

	assert_true(view_of(board, SHOULDERS).is_selected())


func test_an_empty_choice_selects_nothing() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.STORAGE)
	board.set_selected_instance_id(SHOULDERS)

	board.set_selected_instance_id("")

	for view in views_of(board):
		assert_false(view.is_selected(), view.instance_id)


func test_a_right_click_on_an_item_reports_the_choice_upwards() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true

	view_of(board, SHOULDERS)._gui_input(right_click)

	assert_signal_emit_count(board, "item_selected", 1)
	assert_signal_emitted_with_parameters(board, "item_selected", [SHOULDERS])
