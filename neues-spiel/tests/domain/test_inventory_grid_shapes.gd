extends GutTest

# Portiert aus inventoryGrid.test.ts (TheIdle), 4 Tests: "rotateShape" (3) und "getOccupiedCells"
# (1). Dazu zwei Tests ohne Vorlage: Die drei Drehtests der Referenz bestehen auch dann, wenn die
# Form gespiegelt (x und y vertauscht) statt gedreht wird, denn ein Balken wird dabei senkrecht,
# vier Spiegelungen ergeben wieder die Ausgangsform und die Zellenzahl bleibt gleich. Die neuen
# Tests rechnen die Drehung eines L von Hand nach.


func _as_set(cells: Array[Vector2i]) -> Dictionary[Vector2i, bool]:
	var cell_set: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		cell_set[cell] = true
	return cell_set


# rotate_shape


func test_a_horizontal_bar_turns_into_a_vertical_bar() -> void:
	var rotated := InventoryGrid.rotate_shape(GridFixture.cells("bar"), 1)

	assert_eq(rotated, [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)] as Array[Vector2i])


func test_the_shape_returns_to_the_original_after_four_quarter_turns() -> void:
	var original := GridFixture.cells("corner")
	var rotated := original
	for _turn in 4:
		rotated = InventoryGrid.rotate_shape(rotated, 1)

	assert_eq(_as_set(rotated), _as_set(original))


func test_rotating_keeps_the_cell_count_constant() -> void:
	for quarter_turns in InventoryGrid.ROTATIONS:
		assert_eq(InventoryGrid.rotate_shape(GridFixture.cells("corner"), quarter_turns).size(), 3)


# Zusätze: Richtung der Drehung


func test_a_quarter_turn_rotates_clockwise_instead_of_mirroring() -> void:
	# Das L ["X.", "XX"] im Uhrzeigersinn gedreht: die linke Spalte wird zur oberen Zeile, die untere
	# Zeile zur linken Spalte, also ["XX", "X."].
	var rotated := InventoryGrid.rotate_shape(GridFixture.cells("corner"), 1)

	var expected_cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
	assert_eq(_as_set(rotated), _as_set(expected_cells))


func test_two_quarter_turns_rotate_by_half_a_circle() -> void:
	# ["X.", "XX"] um 180 Grad: ["XX", ".X"].
	var rotated := InventoryGrid.rotate_shape(GridFixture.cells("corner"), 2)

	var expected_cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]
	assert_eq(_as_set(rotated), _as_set(expected_cells))


func test_rotating_does_not_change_the_given_shape() -> void:
	var original := GridFixture.cells("corner")

	InventoryGrid.rotate_shape(original, 1)

	assert_eq(original, GridFixture.cells("corner"))


# get_occupied_cells


func test_the_rotated_shape_is_offset_by_the_placement_position() -> void:
	var cells := InventoryGrid.get_occupied_cells(
		GridFixture.cells("bar"), GridFixture.placement(2, 1, 1)
	)

	assert_eq(cells, [Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)] as Array[Vector2i])


# Spiegeln (ohne TS-Vorlage)


func test_a_mirrored_placement_occupies_the_mirrored_cells() -> void:
	# ["X.", "XX"] gespiegelt: [".X", "XX"], an Position (3, 1).
	var cells := InventoryGrid.get_occupied_cells(
		GridFixture.cells("corner"), GridPlacement.create(3, 1, 0, true)
	)

	var expected_cells: Array[Vector2i] = [Vector2i(4, 1), Vector2i(3, 2), Vector2i(4, 2)]
	assert_eq(_as_set(cells), _as_set(expected_cells))


func test_rotate_shape_does_not_mirror() -> void:
	assert_eq(
		_as_set(InventoryGrid.rotate_shape(GridFixture.cells("corner"), 0)),
		_as_set(GridFixture.cells("corner"))
	)


func test_moving_an_item_keeps_it_mirrored_where_it_was_dropped() -> void:
	var shapes := GridFixture.shapes()
	var entries: Array[GridItemEntry] = []
	var addition := InventoryGrid.add_item_to_grid(
		entries, Vector2i(4, 4), shapes, "corner", "corner-1"
	)
	assert_true(addition.is_ok)

	var placement := GridPlacement.create(1, 1, 0, true)
	var check := InventoryGrid.check_placement(
		(addition as GridAddition).entries,
		Vector2i(4, 4),
		shapes,
		GridFixture.cells("corner"),
		placement,
		"corner-1"
	)

	assert_true(check.is_ok)
