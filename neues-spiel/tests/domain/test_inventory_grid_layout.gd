extends GutTest

# Portiert aus inventoryGrid.test.ts (TheIdle), 5 Tests: "validateGridLayout". Die Tests zur echten
# Raster-Config ("inventoryGrid.config", 4) und buildStarterStorageGrid (1) kommen dazu, sobald
# GameContent die Raster-Config hält.


func _validate(entries: Array[GridItemEntry]) -> Outcome:
	return InventoryGrid.validate_grid_layout(entries, GridFixture.SMALL_GRID, GridFixture.shapes())


func test_an_empty_layout_and_a_valid_one_are_accepted() -> void:
	var valid_entries: Array[GridItemEntry] = [
		GridFixture.entry("a", "square", 0, 0), GridFixture.entry("b", "bar", 0, 2)
	]

	assert_true(_validate([]).is_ok)
	assert_true(_validate(valid_entries).is_ok)


func test_an_out_of_bounds_item_is_rejected() -> void:
	var result := _validate([GridFixture.entry("a", "square", 2, 2)])

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_OUT_OF_BOUNDS)


func test_overlapping_items_are_rejected() -> void:
	var result := _validate(
		[GridFixture.entry("a", "square", 0, 0), GridFixture.entry("b", "bar", 1, 1)]
	)

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_OVERLAP)


func test_a_duplicated_instance_id_is_rejected() -> void:
	var result := _validate(
		[GridFixture.entry("a", "square", 0, 0), GridFixture.entry("a", "bar", 0, 2)]
	)

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_DUPLICATE_INSTANCE)


func test_an_item_without_a_shape_is_rejected() -> void:
	var result := _validate([GridFixture.entry("a", "ghost", 0, 0)])

	assert_false(result.is_ok)
	assert_eq(result.code, ErrorCodes.GRID_UNKNOWN_ITEM)
