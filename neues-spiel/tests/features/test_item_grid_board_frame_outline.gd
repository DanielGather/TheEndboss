extends FrameBoardTestCase

# Neu, ohne Vorbild in TheIdle (Wunsch von Daniel vom 22.11.2026, PRD_Rahmen_Umrandung 4): Im
# aktiven Raster zeichnet ein Rahmen keine Felder mehr. Die Rahmen-Ebene über den Items zieht eine
# dünne Linie in der Farbe seines Typs (24.11.2026)
# um seine Bonusfläche und zeichnet an ihrer oberen linken Ecke einen Griff mit
# Symbol; nur der Griff fängt die Maus (Ziehen, Umschalt + Klick, Infokasten), mit dem Zeiger zum
# Verschieben. Fährt die Maus auf den Griff, hebt die Ebene die Umrandung hervor. Seit 23.11.2026
# (Daniel) sieht ein Rahmen im Lager genauso aus; dort belegt er seine Fläche, sie ist getönt und
# nimmt (wie der Griff) die Maus an. Keilrahmen bei (0, 0): oberste linke Zelle der Fläche (1, 1),
# der Griff sitzt mit seiner Mitte auf ihrer oberen linken Ecke.


func _handle_center() -> Vector2:
	return Vector2(1.0, 1.0) * float(ui_config.cell_size_px)


func test_a_frame_in_the_active_grid_is_an_outline_with_a_handle() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var display := board.get_frame_displays()[0]

	assert_true(display.is_outline)
	assert_eq(display.get_handle_corner(), Vector2i(1, 1))
	var view := view_of(board, FRAME)
	assert_true(view._has_point(_handle_center()), "der Griff")
	var frame_cell := display.frame_cells[display.frame_cells.size() - 1]
	assert_false(
		view._has_point((Vector2(frame_cell) + Vector2(0.5, 0.5)) * float(ui_config.cell_size_px)),
		"ein Rahmenfeld fängt die Maus nicht mehr"
	)
	assert_eq(view.mouse_default_cursor_shape, Control.CURSOR_MOVE)


func test_the_frame_view_draws_no_tile_and_shows_no_icon() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var view := view_of(board, FRAME)

	assert_true(view.is_outline())
	for child in view.get_children():
		assert_false((child as CanvasItem).visible, child.name)


func test_the_handle_lies_where_the_layer_draws_it() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var display := board.get_frame_displays()[0]
	var cell_size := float(ui_config.cell_size_px)

	var drawn := display.get_handle_rect(cell_size, frame_ui_config.handle_size_px)

	assert_eq(drawn.get_center(), _handle_center())
	assert_eq(drawn.size, Vector2.ONE * frame_ui_config.handle_size_px)


func test_hovering_the_handle_highlights_the_outline() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var view := view_of(board, FRAME)

	view.mouse_entered.emit()
	assert_eq(board.get_frame_layer().hovered_frame_id, FRAME)

	view.mouse_exited.emit()
	assert_eq(board.get_frame_layer().hovered_frame_id, "")


func test_a_frame_in_the_storage_looks_like_in_the_active_grid() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.STORAGE)
	var view := view_of(board, STORAGE_FRAME)
	var cell_edge := float(ui_config.cell_size_px)

	assert_true(board.get_frame_displays()[0].is_outline)
	assert_true(board.get_frame_displays()[0].is_dimmed, "getönte Fläche")
	assert_true(view.is_outline())
	assert_true(view._has_point(Vector2(1.5, 1.5) * cell_edge), "Feld der Fläche")
	assert_false(view._has_point(Vector2(1.5, 0.5) * cell_edge), "Rahmenfeld belegt nichts")


func test_dragging_a_frame_in_the_active_grid_previews_its_area() -> void:
	_start_with_a_frame_and_a_hat_in_the_storage()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	board._can_drop_data(pointer_for(0, 0, Vector2i(6, 5)), drag_data_of(FRAME))

	assert_eq(describe_cells(board.get_preview_cells()), "1,1 1,2 2,1 2,2 2,3 3,1 3,2 3,3 4,2")
	assert_true(board.get_frame_layer().highlight_cells.is_empty(), "keine zweite Tönung")


func test_the_outline_of_the_shape_preview_is_gold_and_thin() -> void:
	assert_eq(frame_ui_config.validate(), [] as Array[String])
	assert_gt(frame_ui_config.outline_color.r, frame_ui_config.outline_color.b, "golden")
	assert_lte(frame_ui_config.outline_width_px, 2.0)
	assert_not_null(frame_ui_config.handle_icon)


# Neu (Daniel 24.11.2026): Linie und Griff haben die Farbe des Typs, im aktiven Raster und im Lager.
func test_a_frame_has_the_color_of_its_type_in_both_grids() -> void:
	_start_with_hat_in_the_frame()
	var base := GameState.save_data
	var types: Dictionary[String, String] = {FRAME: "krit", STORAGE_FRAME: "fluss"}
	start_game_with(base.with_meta_progression(base.meta_progression.with_frame_types(types)))
	var type_config := GameState.game_content.frame_types

	var active := build_board(GridLayouts.GridName.ACTIVE).get_frame_displays()[0]
	var storage := build_board(GridLayouts.GridName.STORAGE).get_frame_displays()[0]

	assert_eq(active.accent_color, type_config.get_type("krit").accent_color)
	assert_eq(storage.accent_color, type_config.get_type("fluss").accent_color)
