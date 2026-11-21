extends FrameBoardTestCase

# Neu, ohne TS-Vorlage (PRD Juwelier 9.1): Rahmenfarbe, Bonusfelder, Füllstand und Leuchten.
# Erwartete Werte: siehe `FrameBoardTestCase`.

# Rahmenfarbe und Bonusfelder


func test_a_frame_in_the_active_grid_is_drawn_in_the_frame_color() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_eq(view_of(board, FRAME).tile_tint, frame_ui_config.frame_color)
	assert_eq(
		view_of(board, HAT).tile_tint, Color.TRANSPARENT, "normale Items bleiben wie sie sind"
	)


func test_a_frame_in_the_storage_is_dimmed() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var expected_color := frame_ui_config.frame_color
	expected_color.a *= frame_ui_config.storage_dim_factor
	assert_eq(view_of(board, STORAGE_FRAME).tile_tint, expected_color)


func test_the_board_hands_the_layer_the_bonus_cells_of_the_frame() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var displays := board.get_frame_displays()

	assert_eq(displays.size(), 1)
	assert_eq(describe_cells(displays[0].bonus_cells), "1,1 1,2 2,1 2,2 2,3 3,1 3,2 3,3 4,2")
	assert_eq(displays[0].frame_cells.size(), 11)
	assert_false(displays[0].is_dimmed)


func test_a_rotated_frame_has_its_bonus_cells_in_the_rotated_places() -> void:
	# Eine Vierteldrehung: Der Rahmen (6 x 5) wird 5 x 6; das Bonusfeld (1,1) des Rahmens liegt
	# nach der Drehung (x, y) -> (-y, x), normalisiert (+4 in x) bei (3,1).
	_start_with(
		[GridItemEntry.create(FRAME, "copper_wedge_frame", 0, 0, 1)] as Array[GridItemEntry],
		[] as Array[GridItemEntry]
	)
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var bonus_cells := board.get_frame_displays()[0].bonus_cells

	assert_eq(bonus_cells.size(), 9)
	assert_true(bonus_cells.has(Vector2i(3, 1)))


func test_the_layer_does_not_catch_the_mouse() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_eq(board.get_frame_layer().mouse_filter, Control.MOUSE_FILTER_IGNORE)


# Füllstand und Leuchten


func test_the_fill_level_shows_how_many_bonus_cells_are_used() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var display := board.get_frame_displays()[0]

	assert_eq(display.fill_text, "4 / 9")
	assert_false(display.is_complete)


func test_a_frame_that_is_not_full_does_not_glow() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_false(board.get_frame_layer().is_glowing())


func test_a_full_frame_shows_nine_of_nine_with_a_check_mark_and_glows() -> void:
	_start_with_the_frame_full()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var display := board.get_frame_displays()[0]

	assert_eq(display.fill_text, "9 / 9 ✓")
	assert_true(display.is_complete)
	assert_true(board.get_frame_layer().is_glowing())


func test_the_glow_pulses_between_the_configured_alphas() -> void:
	_start_with_the_frame_full()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var alphas: Array[float] = []

	for _frame in 20:
		await wait_physics_frames(6)
		alphas.append(board.get_frame_layer().get_glow_alpha())

	for alpha: float in alphas:
		assert_between(alpha, frame_ui_config.glow_min_alpha, frame_ui_config.glow_max_alpha)
	assert_gt(alphas.max() - alphas.min(), 0.0, "der Wert ändert sich")


func test_the_glow_stops_when_the_frame_is_no_longer_full() -> void:
	_start_with_the_frame_full()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	assert_true(board.get_frame_layer().is_glowing())

	GameState.save_data = GameState.save_data.with_active_grid(
		[_frame_entry()] as Array[GridItemEntry]
	)
	GameState.grid_changed.emit()

	assert_false(board.get_frame_layer().is_glowing())
	assert_eq(board.get_frame_displays()[0].fill_text, "0 / 9")


func test_the_storage_shows_no_fill_level_and_no_glow() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var display := board.get_frame_displays()[0]

	assert_eq(display.fill_text, "")
	assert_true(display.is_dimmed)
	assert_false(board.get_frame_layer().is_glowing())


# Flag aus


func test_with_the_feature_off_the_board_shows_no_frame_extras() -> void:
	# Der Inhalt gehört allen Tests dieser Datei: Das Flag wird danach wieder eingesetzt.
	var original_flags := game_content.feature_flags
	game_content.feature_flags = FeatureFlags.new()
	game_content.feature_flags.jewelcrafting = false
	_start_with_the_frame_full()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_true(board.get_frame_displays().is_empty())
	assert_false(board.get_frame_layer().is_glowing())
	assert_eq(view_of(board, FRAME).tile_tint, Color.TRANSPARENT)
	assert_true(view_of(board, HAT).extra_tooltip_lines.is_empty())
	assert_almost_eq(view_of(board, HAT)._item_stats.max_hp, 5.0, 0.0001, "kein Rahmenbonus")
	game_content.feature_flags = original_flags


func test_a_click_on_an_item_on_a_frame_cell_hits_the_item() -> void:
	# PRD_Rahmen_Umrandung: Ein Ring liegt auf einem Rahmenfeld. Der Rahmen liegt über den Items
	# (sein Griff muss erreichbar sein), fängt die Maus aber nur an seinem Griff.
	_start_with(
		(
			[
				GridItemEntry.create("ring-on-frame", "copper_ring", 1, 0, 0),
				GridItemEntry.create(FRAME, "copper_octagon_frame", 0, 0, 0),
			]
			as Array[GridItemEntry]
		),
		[] as Array[GridItemEntry]
	)
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var cell_center := Vector2(1.5, 0.5) * float(ui_config.cell_size_px)

	assert_gt(view_of(board, FRAME).get_index(), view_of(board, "ring-on-frame").get_index())
	assert_false(view_of(board, FRAME)._has_point(cell_center), "nicht auf dem Rahmenfeld")
	assert_true(
		view_of(board, "ring-on-frame")._has_point(
			Vector2(0.5, 0.5) * float(ui_config.cell_size_px)
		)
	)
