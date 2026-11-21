extends FrameBoardTestCase

# Neu, ohne TS-Vorlage (PRD Juwelier 9.2): Hervorhebung der Bonusfelder beim Ziehen.
# Erwartete Werte: siehe `FrameBoardTestCase`.

# Vorschau beim Ziehen


func test_a_dragged_item_that_lies_completely_in_the_frame_lights_up_its_cells_green() -> void:
	_start_with_a_frame_and_a_hat_in_the_storage()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(
		pointer_for(1, 1, Vector2i(2, 2)), drag_data_of(STORAGE_HAT)
	)

	assert_true(can_drop)
	var layer := board.get_frame_layer()
	assert_eq(describe_cells(layer.highlight_cells), "1,1 1,2 2,1 2,2")
	assert_eq(layer.highlight_color, frame_ui_config.item_fits_color)


func test_a_dragged_item_outside_the_frame_gets_no_green_cells() -> void:
	_start_with_a_frame_and_a_hat_in_the_storage()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(
		pointer_for(6, 0, Vector2i(2, 2)), drag_data_of(STORAGE_HAT)
	)

	assert_true(can_drop)
	assert_true(board.get_frame_layer().highlight_cells.is_empty())


func test_a_dragged_item_that_does_not_fit_gets_no_green_cells() -> void:
	# Bei (7,5) ragt der Hut über den Rand des Rasters: Er passt nicht.
	_start_with_a_frame_and_a_hat_in_the_storage()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(
		pointer_for(7, 5, Vector2i(2, 2)), drag_data_of(STORAGE_HAT)
	)

	assert_false(can_drop)
	assert_true(board.get_frame_layer().highlight_cells.is_empty())


func test_a_dragged_item_on_frame_cells_fits_but_gets_no_green_cells() -> void:
	# Der Hut bei (3,1) liegt zur Hälfte auf dem Rahmenfeld (4,1). Seit PRD_Rahmen_Umrandung
	# (Etappe 2) belegt ein Rahmen im aktiven Raster keine Felder: Er passt, liegt aber nicht ganz
	# in der Fläche, also bleibt sie dunkel.
	_start_with_a_frame_and_a_hat_in_the_storage()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(
		pointer_for(3, 1, Vector2i(2, 2)), drag_data_of(STORAGE_HAT)
	)

	assert_true(can_drop)
	assert_true(board.get_frame_layer().highlight_cells.is_empty())


func test_the_green_cells_go_away_when_the_preview_is_cleared() -> void:
	_start_with_a_frame_and_a_hat_in_the_storage()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	board._can_drop_data(pointer_for(1, 1, Vector2i(2, 2)), drag_data_of(STORAGE_HAT))

	board.clear_preview()

	assert_true(board.get_frame_layer().highlight_cells.is_empty())


func test_a_dragged_frame_shows_the_bonus_cells_it_would_enclose() -> void:
	_start_with_a_free_frame_and_items_in_the_storage()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	board._can_drop_data(pointer_for(0, 0, Vector2i(6, 5)), drag_data_of(STORAGE_FRAME))

	# Im aktiven Raster liegt der Rahmen als Umrandung: Die Vorschau zeigt seine Fläche (grün), eine
	# zweite Tönung der Rahmen-Ebene gibt es nicht (PRD_Rahmen_Umrandung 4).
	assert_eq(describe_cells(board.get_preview_cells()), "1,1 1,2 2,1 2,2 2,3 3,1 3,2 3,3 4,2")
	assert_eq(board.get_preview_color(), ui_config.preview_valid_color)
	assert_true(board.get_frame_layer().highlight_cells.is_empty())


func test_a_dragged_frame_follows_the_mirroring() -> void:
	_start_with_a_free_frame_and_items_in_the_storage()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var drag_data := drag_data_of(STORAGE_FRAME)
	board._can_drop_data(pointer_for(0, 0, Vector2i(6, 5)), drag_data)

	drag_data.mirror()

	# Spiegelt man den Keilrahmen, liegt das Bonusfeld (1,1) bei (4,1).
	var cells := board.get_preview_cells()
	assert_eq(cells.size(), 9)
	assert_true(cells.has(Vector2i(4, 1)))
	assert_false(cells.has(Vector2i(1, 1)))
