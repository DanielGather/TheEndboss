extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier 5.2), geändert nach Daniels Wunsch vom 23.11.2026: Ein Rahmen
# sieht überall aus wie im aktiven Raster. Außerhalb davon (Lager, Taschen, Fächer) belegt er
# deshalb genau seine Bonusfläche; seine Rahmenfelder belegen nichts und dürfen über den Rand
# ragen. Form von Hand: 3 x 3, Fläche 1 Feld in der Mitte (bei Position 0,0 also Feld 1,1).


func _frame_shapes() -> Dictionary[String, ItemShape]:
	var shapes := GridFixture.shapes()
	shapes["frame"] = ItemShape.from_rows(PackedStringArray(["XXX", "XOX", "XXX"]))
	return shapes


func _frame_cells() -> Array[Vector2i]:
	return _frame_shapes()["frame"].get_cells()


func _frame_bonus_cells() -> Array[Vector2i]:
	return _frame_shapes()["frame"].get_bonus_cells()


func _single_cell() -> Array[Vector2i]:
	return GridFixture.cells("square").slice(0, 1)


func _check_frame(entries: Array[GridItemEntry], grid: Vector2i, column: int, row: int) -> Outcome:
	return InventoryGrid.check_placement(
		entries,
		grid,
		_frame_shapes(),
		_frame_cells(),
		GridFixture.placement(column, row),
		"",
		_frame_bonus_cells()
	)


func test_the_frame_cells_of_a_shape_move_with_its_position() -> void:
	var cells := InventoryGrid.get_occupied_cells(_frame_cells(), GridFixture.placement(1, 1))

	assert_eq(cells.size(), 8)
	assert_false(cells.has(Vector2i(2, 2)), "die Mitte ist die Fläche, kein Rahmenfeld")


func test_the_bonus_cells_of_a_frame_move_with_its_position() -> void:
	var bonus_cells := InventoryGrid.get_bonus_cells(
		_frame_cells(), _frame_bonus_cells(), GridFixture.placement(1, 1)
	)

	assert_eq(bonus_cells, [Vector2i(2, 2)] as Array[Vector2i])


func test_an_item_on_the_bonus_area_of_a_stored_frame_overlaps() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("frame-1", "frame", 0, 0)]

	var outcome := InventoryGrid.check_placement(
		entries, Vector2i(4, 4), _frame_shapes(), _single_cell(), GridFixture.placement(1, 1)
	)

	assert_eq(outcome.code, ErrorCodes.GRID_OVERLAP)


func test_an_item_where_the_frame_cells_are_is_allowed() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("frame-1", "frame", 0, 0)]

	var outcome := InventoryGrid.check_placement(
		entries, Vector2i(4, 4), _frame_shapes(), _single_cell(), GridFixture.placement(0, 0)
	)

	assert_true(outcome.is_ok)


func test_the_frame_cells_may_stick_out_of_the_grid() -> void:
	assert_true(_check_frame([], Vector2i(1, 1), -1, -1).is_ok)


func test_a_frame_with_its_bonus_area_outside_the_grid_is_rejected() -> void:
	assert_eq(_check_frame([], Vector2i(1, 1), 0, 0).code, ErrorCodes.GRID_OUT_OF_BOUNDS)


func test_two_frames_may_share_frame_cells_but_not_their_areas() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("frame-1", "frame", -1, -1)]

	assert_true(_check_frame(entries, Vector2i(2, 1), 0, -1).is_ok)
	assert_eq(_check_frame(entries, Vector2i(2, 1), -1, -1).code, ErrorCodes.GRID_OVERLAP)


func test_the_first_fit_of_a_frame_puts_its_area_in_the_top_left_corner() -> void:
	var placement := InventoryGrid.find_first_fit([], Vector2i(1, 1), _frame_shapes(), "frame")

	assert_not_null(placement)
	assert_eq(placement.get_position(), Vector2i(-1, -1))


func test_a_stored_frame_counts_its_bonus_area_as_occupied() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("frame-1", "frame", 0, 0)]

	assert_eq(InventoryGrid.count_occupied_cells(entries, _frame_shapes()), 1)
