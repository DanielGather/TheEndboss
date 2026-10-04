extends ItemGridBoardTestCase

# Neu, ohne TS-Vorlage: `resolveDropTarget` und die Vorschau in InventoryGrids.tsx/GridBoard.tsx
# (TheIdle). Hier mit Godots Drag & Drop: `_can_drop_data(at_position, data)` wird bei jeder
# Mausbewegung über dem Raster aufgerufen. Das Raster rechnet die Zelle unter dem Zeiger
# (`GridGeometry.pointer_to_grid_position`, das Item hängt mit der Mitte am Zeiger) und fragt den
# `GameState` (`check_grid_move`, Entscheidung der Domain: `plan_grid_move`); es rechnet nichts
# selbst. Die Zielzellen färben sich grün (passt) oder rot (passt nicht), Farben aus der
# `InventoryGridUiConfig` (Beschluss 40). Gezeigt werden nur Zellen innerhalb des Rasters.
# Ein Ziehen ändert den Spielstand nie, erst `_drop_data` (test_item_grid_board_drop.gd).
#
# Erwartete Werte (aus der Config, von Hand): aktives Raster 4 x 6 (Spalten 0 bis 3, Zeilen 0 bis
# 5), Lager 12 x 12; iron_hat 2 x 2, iron_shoulders 3 x 1 (gedreht 1 x 3). Der Standard-Spielstand
# steht in `ItemGridBoardTestCase`: Der Kupferhut hat-1 belegt im aktiven Raster die Zellen 0,0 bis
# 1,1.

# Gültig und ungültig


func test_a_free_spot_accepts_the_item_and_shows_a_green_preview() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	assert_true(can_drop)
	assert_true(board.has_preview())
	assert_true(board.is_preview_valid())
	assert_eq(board.get_preview_color(), ui_config.preview_valid_color)
	assert_eq(describe_cells(board.get_preview_cells()), "2,2 2,3 3,2 3,3")


func test_an_occupied_spot_refuses_the_item_and_shows_a_red_preview() -> void:
	# Der Kupferhut belegt 0,0 bis 1,1: Das Starter-Item bei 1,1 überlappt ihn.
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(starter_hat_pointer_at(1, 1), drag_data_of(STARTER_HAT))

	assert_false(can_drop)
	assert_true(board.has_preview())
	assert_false(board.is_preview_valid())
	assert_eq(board.get_preview_color(), ui_config.preview_invalid_color)
	assert_eq(describe_cells(board.get_preview_cells()), "1,1 1,2 2,1 2,2")


func test_a_spot_beyond_the_edge_refuses_the_item_and_shows_only_the_cells_inside() -> void:
	# Bei Spalte 3 reicht der 2 breite Hut bis Spalte 4: Das Raster hat die Spalten 0 bis 3.
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(starter_hat_pointer_at(3, 2), drag_data_of(STARTER_HAT))

	assert_false(can_drop)
	assert_false(board.is_preview_valid())
	assert_eq(describe_cells(board.get_preview_cells()), "3,2 3,3", "nur die Zellen im Raster")


func test_a_spot_beyond_the_bottom_edge_shows_only_the_cells_inside() -> void:
	# Das aktive Raster hat die Zeilen 0 bis 5: Bei Zeile 5 liegt die untere Hälfte des Huts draußen.
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(starter_hat_pointer_at(2, 5), drag_data_of(STARTER_HAT))

	assert_false(can_drop)
	assert_eq(describe_cells(board.get_preview_cells()), "2,5 3,5")


func test_a_spot_beyond_the_left_edge_shows_only_the_cells_inside() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(starter_hat_pointer_at(-1, 2), drag_data_of(STARTER_HAT))

	assert_false(can_drop)
	assert_eq(describe_cells(board.get_preview_cells()), "0,2 0,3")


func test_a_spot_beyond_the_top_edge_shows_only_the_cells_inside() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(starter_hat_pointer_at(2, -1), drag_data_of(STARTER_HAT))

	assert_false(can_drop)
	assert_eq(describe_cells(board.get_preview_cells()), "2,0 3,0")


func test_a_spot_completely_outside_shows_nothing() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(starter_hat_pointer_at(8, 8), drag_data_of(STARTER_HAT))

	assert_false(can_drop)
	assert_false(board.has_preview())


func test_the_item_may_stay_on_its_own_place() -> void:
	# Beim Verschieben zählt die eigene alte Lage nicht als belegt.
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var can_drop := board._can_drop_data(starter_hat_pointer_at(0, 0), drag_data_of(HAT))

	assert_true(can_drop)
	assert_true(board.is_preview_valid())


func test_dropped_items_from_the_other_grid_are_accepted_too() -> void:
	# Verschieben zwischen den Rastern: aus dem Lager ins aktive Raster und zurück.
	start_with_standard_save()
	var active_board := build_board(GridLayouts.GridName.ACTIVE)
	var storage_board := build_board(GridLayouts.GridName.STORAGE)

	assert_true(
		active_board._can_drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))
	)
	assert_true(storage_board._can_drop_data(starter_hat_pointer_at(6, 4), drag_data_of(HAT)))
	assert_eq(describe_cells(storage_board.get_preview_cells()), "6,4 6,5 7,4 7,5")


func test_the_item_hangs_with_its_center_on_the_pointer() -> void:
	# Ein 2 x 2 großes Item mit der Mitte genau auf der Ecke zwischen vier Zellen: Es liegt
	# 1 Zelle links und oben davon (pointer_to_grid_position).
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	board._can_drop_data(pointer_at(3.0, 4.0), drag_data_of(STARTER_HAT))

	assert_eq(describe_cells(board.get_preview_cells()), "2,3 2,4 3,3 3,4")


func test_the_pointer_is_measured_from_inside_the_frame() -> void:
	# Die Zelle 0,0 beginnt hinter dem Rahmen (2 px). Die 3 breiten Schultern hängen mit der Mitte am
	# Zeiger: 1,99 Zellen hinter dem Rahmen sind 0,49 Zellen rechts der Mitte der ersten Zelle, also
	# Spalte 0. Ohne den Rahmen wären es 1,99 * 44 + 2 = 89,56 Pixel = 0,54 Zellen und damit Spalte 1.
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var pointer := Vector2(BORDER + 1.99 * CELL, BORDER + 0.5 * CELL)

	board._can_drop_data(pointer, drag_data_of(SHOULDERS))

	assert_eq(describe_cells(board.get_preview_cells()), "0,0 1,0 2,0")
