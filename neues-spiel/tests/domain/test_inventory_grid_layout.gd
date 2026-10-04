extends GutTest

# Portiert aus inventoryGrid.test.ts (TheIdle), 10 Tests: "validateGridLayout" (5),
# "inventoryGrid.config" (4) und "buildStarterStorageGrid" (1). Die Config-Tests laufen gegen die
# echte `game_content.tres` (`getItemShape` aus ITEM_DEFS wird zu
# `GameContent.get_equipment_shapes_by_item_id()`). Zusätze am Ende: Starter-Raster mit einem
# kleinen, gebauten Inhalt.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent
	assert_not_null(_content, "%s lässt sich nicht als GameContent laden" % GAME_CONTENT_PATH)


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


# inventoryGrid.config (die echten Formen und Raster)


func test_every_equipment_item_has_a_valid_shape() -> void:
	var shape_by_item_id := _content.get_equipment_shapes_by_item_id()

	var equipment_count := 0
	for content_item in _content.items:
		if not content_item is GridEquipmentItemDef:
			continue
		equipment_count += 1
		assert_true(shape_by_item_id.has(content_item.id), "Form für %s" % content_item.id)
		assert_false(
			shape_by_item_id[content_item.id].get_cells().is_empty(),
			"Zellen für %s" % content_item.id
		)
	assert_gt(equipment_count, 0)


func test_resources_have_no_shape_so_they_can_never_be_placed_in_the_grid() -> void:
	var shape_by_item_id := _content.get_equipment_shapes_by_item_id()
	var storage_size := _content.inventory_grid_config.storage_grid_size

	assert_false(shape_by_item_id.has("ingot_copper"))
	assert_false(shape_by_item_id.has("unknown_item"))
	assert_null(InventoryGrid.find_first_fit([], storage_size, shape_by_item_id, "ingot_copper"))


func test_the_shoulders_are_read_as_three_cells_in_a_row() -> void:
	var cells := _content.get_equipment_shapes_by_item_id()["iron_shoulders"].get_cells()

	assert_eq(cells, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i])


func test_every_equipment_item_fits_into_the_empty_storage_and_active_grid() -> void:
	var shape_by_item_id := _content.get_equipment_shapes_by_item_id()
	var grid_config := _content.inventory_grid_config

	for item_id: String in shape_by_item_id.keys():
		assert_not_null(
			InventoryGrid.find_first_fit(
				[], grid_config.storage_grid_size, shape_by_item_id, item_id
			),
			"%s im Lager" % item_id
		)
		assert_not_null(
			InventoryGrid.find_first_fit(
				[], grid_config.active_grid_size, shape_by_item_id, item_id
			),
			"%s im aktiven Raster" % item_id
		)


# buildStarterStorageGrid


func test_every_starter_item_is_placed_without_overlap_and_with_stable_ids() -> void:
	var storage_grid := InventoryGrid.build_starter_storage_grid(_content)

	var item_ids: Array[String] = []
	for grid_entry in storage_grid:
		item_ids.append(grid_entry.item_id)
	assert_eq(item_ids, _content.inventory_grid_config.starter_storage_item_ids)
	assert_true(
		(
			InventoryGrid
			. validate_grid_layout(
				storage_grid,
				_content.inventory_grid_config.storage_grid_size,
				_content.get_equipment_shapes_by_item_id()
			)
			. is_ok
		)
	)
	assert_eq(
		GridFixture.describe(InventoryGrid.build_starter_storage_grid(_content)),
		GridFixture.describe(storage_grid)
	)


# Zusätze: Starter-Raster mit gebautem Inhalt


func test_the_instance_ids_contain_the_index_and_the_item_id() -> void:
	var storage_grid := InventoryGrid.build_starter_storage_grid(_content)

	var instance_ids: Array[String] = []
	for grid_entry in storage_grid:
		instance_ids.append(grid_entry.instance_id)
	assert_eq(
		instance_ids,
		["starter-0-iron_hat", "starter-1-copper_gloves", "starter-2-copper_boots"] as Array[String]
	)


func test_a_starter_item_without_space_is_skipped_and_the_index_still_counts() -> void:
	var content := ContentFixture.build_content()
	content.inventory_grid_config.storage_grid_size = Vector2i(2, 2)
	content.inventory_grid_config.starter_storage_item_ids = (
		["iron_hat", "iron_hat"] as Array[String]
	)

	var storage_grid := InventoryGrid.build_starter_storage_grid(content)

	assert_eq(GridFixture.describe(storage_grid), ["starter-0-iron_hat:iron_hat@0,0/0"])


func test_without_starter_items_the_storage_starts_empty() -> void:
	var content := ContentFixture.build_content()
	content.inventory_grid_config.starter_storage_item_ids = [] as Array[String]

	assert_eq(InventoryGrid.build_starter_storage_grid(content).size(), 0)
