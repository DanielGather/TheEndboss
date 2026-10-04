extends GutTest

# Portiert aus inventoryGrid.test.ts (TheIdle), 14 Tests: "checkPlacement" (7), "findFirstFit" (5)
# und "addItemToGrid" (2). Die übrigen Tests der Datei stehen woanders:
# - parseShapeRows (2) und describeShapeRowsProblem (2): test_item_shape.gd (seit Phase 2)
# - rotateShape (3) und getOccupiedCells (1): test_inventory_grid_shapes.gd
# - validateGridLayout (5), "inventoryGrid.config" (4), buildStarterStorageGrid (1):
#   test_inventory_grid_layout.gd
# - planGridMove (6): test_inventory_grid_move.gd
# - repairGridLayouts (6): test_inventory_grid_repair.gd
# - validateInventoryGridConfig (5): test_game_content_references.gd (Verweisprüfung in GameContent)
#
# Unterschiede zur Referenz: Zellen sind `Vector2i` (x = Spalte, y = Zeile). `check_placement` gibt
# ein `Outcome` mit dem Code aus `ErrorCodes` statt `{ ok, code }` zurück, `find_first_fit` eine
# `GridPlacement` oder null. `add_item_to_grid` gibt ein `Outcome` zurück (Erfolg: `GridAddition`
# mit dem neuen Raster), damit "kein Platz" (GRID_NO_SPACE) und "keine Form" (GRID_UNKNOWN_ITEM)
# unterscheidbar bleiben; die Referenz gibt in beiden Fällen null zurück.

# check_placement


func _check_placement(
	entries: Array[GridItemEntry],
	item_id: String,
	placement: GridPlacement,
	ignored_instance_id: String = ""
) -> Outcome:
	return InventoryGrid.check_placement(
		entries,
		GridFixture.SMALL_GRID,
		GridFixture.shapes(),
		GridFixture.cells(item_id),
		placement,
		ignored_instance_id
	)


func test_a_free_spot_inside_the_grid_is_accepted() -> void:
	var result := _check_placement([], "square", GridFixture.placement(1, 1))

	assert_true(result.is_ok)


func test_a_placement_past_the_right_or_bottom_edge_is_rejected() -> void:
	var result := _check_placement([], "square", GridFixture.placement(2, 0))

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_OUT_OF_BOUNDS)


func test_a_placement_at_negative_coordinates_is_rejected() -> void:
	var result := _check_placement([], "square", GridFixture.placement(-1, 0))

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_OUT_OF_BOUNDS)


func test_an_overlap_with_another_item_is_rejected() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("a", "square", 0, 0)]

	var result := _check_placement(entries, "bar", GridFixture.placement(0, 1))

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_OVERLAP)


func test_a_touching_neighbour_without_overlap_is_accepted() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("a", "square", 0, 0)]

	var result := _check_placement(entries, "bar", GridFixture.placement(0, 2))

	assert_true(result.is_ok)


func test_the_moved_items_own_old_position_is_ignored() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("a", "square", 0, 0)]

	var result := _check_placement(entries, "square", GridFixture.placement(1, 0), "a")

	assert_true(result.is_ok)


func test_an_unknown_item_already_in_the_grid_is_reported() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("a", "ghost", 0, 0)]

	var result := _check_placement(entries, "bar", GridFixture.placement(0, 2))

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_UNKNOWN_ITEM)


# find_first_fit


func _assert_placement(placement: GridPlacement, column: int, row: int, quarter_turns: int) -> void:
	assert_not_null(placement, "keine Platzierung gefunden")
	if placement == null:
		return
	assert_eq(placement.column, column, "Spalte")
	assert_eq(placement.row, row, "Zeile")
	assert_eq(placement.rotation_quarter_turns, quarter_turns, "Drehung")


func test_the_first_fit_in_an_empty_grid_is_the_top_left_spot() -> void:
	var placement := InventoryGrid.find_first_fit(
		[], GridFixture.SMALL_GRID, GridFixture.shapes(), "square"
	)

	_assert_placement(placement, 0, 0, 0)


func test_the_first_fit_skips_occupied_cells() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("a", "square", 0, 0)]

	var placement := InventoryGrid.find_first_fit(
		entries, GridFixture.SMALL_GRID, GridFixture.shapes(), "bar"
	)

	_assert_placement(placement, 0, 2, 0)


func test_the_item_is_rotated_when_it_only_fits_turned() -> void:
	var narrow_grid := Vector2i(1, 3)

	var placement := InventoryGrid.find_first_fit([], narrow_grid, GridFixture.shapes(), "bar")

	_assert_placement(placement, 0, 0, 1)


func test_there_is_no_first_fit_when_the_grid_is_full() -> void:
	var entries: Array[GridItemEntry] = [
		GridFixture.entry("a", "square", 0, 0), GridFixture.entry("b", "bar", 0, 2)
	]

	var placement := InventoryGrid.find_first_fit(
		entries, GridFixture.SMALL_GRID, GridFixture.shapes(), "square"
	)

	assert_null(placement)


func test_there_is_no_first_fit_for_an_item_without_a_shape() -> void:
	var placement := InventoryGrid.find_first_fit(
		[], GridFixture.SMALL_GRID, GridFixture.shapes(), "ghost"
	)

	assert_null(placement)


# add_item_to_grid


func test_the_item_is_added_at_the_first_free_spot_without_touching_the_input() -> void:
	var entries: Array[GridItemEntry] = [GridFixture.entry("a", "square", 0, 0)]

	var result := InventoryGrid.add_item_to_grid(
		entries, GridFixture.SMALL_GRID, GridFixture.shapes(), "bar", "b"
	)

	assert_true(result.is_ok)
	var addition := result as GridAddition
	assert_not_null(addition)
	if addition == null:
		return
	assert_eq(GridFixture.describe(addition.entries), ["a:square@0,0/0", "b:bar@0,2/0"])
	assert_eq(GridFixture.describe(entries), ["a:square@0,0/0"])


func test_adding_to_a_full_grid_is_rejected() -> void:
	var entries: Array[GridItemEntry] = [
		GridFixture.entry("a", "square", 0, 0), GridFixture.entry("b", "bar", 0, 2)
	]

	var result := InventoryGrid.add_item_to_grid(
		entries, GridFixture.SMALL_GRID, GridFixture.shapes(), "square", "c"
	)

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_NO_SPACE)


# Zusätze: Fälle, die in der Referenz in `null` zusammenfallen


func test_adding_an_item_without_a_shape_is_rejected_as_unknown() -> void:
	var result := InventoryGrid.add_item_to_grid(
		[], GridFixture.SMALL_GRID, GridFixture.shapes(), "ghost", "g"
	)

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_UNKNOWN_ITEM)


func test_every_grid_failure_carries_a_readable_message() -> void:
	var out_of_bounds := _check_placement([], "square", GridFixture.placement(2, 0))
	var overlap := _check_placement(
		[GridFixture.entry("a", "square", 0, 0)], "bar", GridFixture.placement(0, 1)
	)
	var no_space := InventoryGrid.add_item_to_grid(
		[GridFixture.entry("a", "square", 0, 0), GridFixture.entry("b", "bar", 0, 2)],
		GridFixture.SMALL_GRID,
		GridFixture.shapes(),
		"square",
		"c"
	)

	for failure: Outcome in [out_of_bounds, overlap, no_space]:
		assert_false(failure.message.is_empty(), failure.code)
