extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier 5.2): Die Bonusfelder eines Rahmens belegen nichts, müssen aber
# im Raster liegen.


func _frame_shapes() -> Dictionary[String, ItemShape]:
	var shapes := GridFixture.shapes()
	shapes["frame"] = ItemShape.from_rows(PackedStringArray(["XXX", "XOX", "XXX"]))
	return shapes


func _frame_cells() -> Array[Vector2i]:
	return _frame_shapes()["frame"].get_cells()


func _frame_bonus_cells() -> Array[Vector2i]:
	return _frame_shapes()["frame"].get_bonus_cells()


func test_a_frame_occupies_only_its_frame_cells() -> void:
	var cells := InventoryGrid.get_occupied_cells(_frame_cells(), GridFixture.placement(1, 1))

	assert_eq(cells.size(), 8)
	assert_false(cells.has(Vector2i(2, 2)), "das Bonusfeld in der Mitte bleibt frei")


func test_the_bonus_cells_of_a_frame_move_with_its_position() -> void:
	var bonus_cells := InventoryGrid.get_bonus_cells(
		_frame_cells(), _frame_bonus_cells(), GridFixture.placement(1, 1)
	)

	assert_eq(bonus_cells, [Vector2i(2, 2)] as Array[Vector2i])


func test_another_item_may_lie_on_a_bonus_cell() -> void:
	var shapes := _frame_shapes()
	var entries: Array[GridItemEntry] = [GridFixture.entry("frame-1", "frame", 0, 0)]

	var outcome := InventoryGrid.check_placement(
		entries,
		Vector2i(4, 4),
		shapes,
		GridFixture.cells("square").slice(0, 1),
		GridFixture.placement(1, 1)
	)

	assert_true(outcome.is_ok)


func test_a_frame_with_bonus_cells_outside_the_grid_is_rejected() -> void:
	# Die Rahmenfelder passen in 3 x 3 genau, bei 2 x 3 ragen sie hinaus: schon die Rahmenfelder
	# melden es. Mit einem Rahmen, dessen X im Raster liegen, ein O aber nicht, meldet es das O.
	var outcome := InventoryGrid.check_placement(
		[],
		Vector2i(2, 3),
		_frame_shapes(),
		_frame_cells(),
		GridFixture.placement(0, 0),
		"",
		_frame_bonus_cells()
	)

	assert_eq(outcome.code, ErrorCodes.GRID_OUT_OF_BOUNDS)


func test_a_frame_in_a_grid_that_is_big_enough_is_placed() -> void:
	var outcome := InventoryGrid.check_placement(
		[],
		Vector2i(3, 3),
		_frame_shapes(),
		_frame_cells(),
		GridFixture.placement(0, 0),
		"",
		_frame_bonus_cells()
	)

	assert_true(outcome.is_ok)


func test_the_first_fit_of_a_frame_keeps_the_bonus_cells_inside_too() -> void:
	var placement := InventoryGrid.find_first_fit([], Vector2i(3, 3), _frame_shapes(), "frame")

	assert_not_null(placement)
	assert_eq(placement.get_position(), Vector2i(0, 0))
	assert_null(InventoryGrid.find_first_fit([], Vector2i(2, 3), _frame_shapes(), "frame"))
