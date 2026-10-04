extends GutTest

# Portiert aus inventoryGrid.test.ts (TheIdle), 6 Tests: "repairGridLayouts". Wie in der Referenz
# laufen sie mit den echten Formen (iron_hat 2 x 2, copper_boots ein L) im echten aktiven Raster aus
# `game_content.tres`. Positionen ganz unten sorgen dafür, dass 2 Zeilen hohe Items über den Rand
# ragen, egal wie groß das Raster in der Config gerade ist.
#
# Unterschied zur Referenz: `repair_grid_layouts` bekommt `GameContent` statt `shapeOf` mit Default.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _content: GameContent
var _active_size: Vector2i
var _bottom_row: int


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent
	assert_not_null(_content, "%s lässt sich nicht als GameContent laden" % GAME_CONTENT_PATH)
	_active_size = _content.inventory_grid_config.active_grid_size
	_bottom_row = _active_size.y - 1


func _hat(instance_id: String, column: int, row: int) -> GridItemEntry:
	return GridFixture.entry(instance_id, "iron_hat", column, row)


func _boots(instance_id: String, column: int, row: int) -> GridItemEntry:
	return GridFixture.entry(instance_id, "copper_boots", column, row)


func _repair(
	active_entries: Array[GridItemEntry], storage_entries: Array[GridItemEntry]
) -> GridLayouts:
	return InventoryGrid.repair_grid_layouts(
		GridLayouts.create(active_entries, storage_entries), _content
	)


func _instance_ids(layouts: GridLayouts) -> Array[String]:
	var instance_ids: Array[String] = []
	for grid_entry in layouts.active_grid + layouts.storage_grid:
		instance_ids.append(grid_entry.instance_id)
	instance_ids.sort()
	return instance_ids


func test_the_same_layouts_come_back_when_every_item_still_fits() -> void:
	var layouts := GridLayouts.create([_hat("h", 0, 0), _boots("b", 2, 0)], [])

	var repaired := InventoryGrid.repair_grid_layouts(layouts, _content)

	assert_same(repaired, layouts)


func test_an_item_that_sticks_out_of_the_grid_moves_to_a_free_spot_in_the_same_grid() -> void:
	var repaired := _repair([_boots("b", 0, _bottom_row)], [])

	assert_eq(_instance_ids(repaired), ["b"] as Array[String])
	assert_eq(repaired.active_grid.size(), 1, "bleibt im aktiven Raster")
	assert_ne(repaired.active_grid[0].row, _bottom_row)
	assert_true(
		(
			InventoryGrid
			. validate_grid_layout(
				repaired.active_grid, _active_size, _content.get_equipment_shapes_by_item_id()
			)
			. is_ok
		)
	)
	assert_eq(repaired.storage_grid.size(), 0)


func test_it_falls_back_to_storage_when_the_active_grid_has_no_space_left() -> void:
	# Aktives Raster komplett mit 2x2-Helmen füllen.
	var filled_active: Array[GridItemEntry] = []
	for row in range(0, _active_size.y - 1, 2):
		for column in range(0, _active_size.x - 1, 2):
			filled_active.append(_hat("h-%d-%d" % [column, row], column, row))
	var active_entries: Array[GridItemEntry] = filled_active.duplicate()
	active_entries.append(_boots("b", 0, _bottom_row))

	var repaired := _repair(active_entries, [])

	assert_eq(GridFixture.describe(repaired.active_grid), GridFixture.describe(filled_active))
	assert_eq(_instance_ids(GridLayouts.create([], repaired.storage_grid)), ["b"] as Array[String])
	assert_true(
		(
			InventoryGrid
			. validate_grid_layout(
				repaired.storage_grid,
				_content.inventory_grid_config.storage_grid_size,
				_content.get_equipment_shapes_by_item_id()
			)
			. is_ok
		)
	)


func test_an_overlap_is_resolved_by_moving_the_later_item_and_no_item_is_lost() -> void:
	var repaired := _repair([_hat("first", 0, 0), _hat("second", 1, 1)], [])

	assert_eq(_instance_ids(repaired), ["first", "second"] as Array[String])
	assert_true(
		(
			InventoryGrid
			. validate_grid_layout(
				repaired.active_grid, _active_size, _content.get_equipment_shapes_by_item_id()
			)
			. is_ok
		)
	)


func test_an_item_without_a_shape_is_left_untouched_instead_of_dropped() -> void:
	var ghost := GridFixture.entry("g", "ghost", 9, 9)
	var layouts := GridLayouts.create([ghost], [])

	var repaired := InventoryGrid.repair_grid_layouts(layouts, _content)

	assert_same(repaired, layouts)


func test_repairing_is_deterministic() -> void:
	var first := _repair([_boots("b", 0, _bottom_row), _hat("h", 0, _bottom_row)], [])
	var second := _repair([_boots("b", 0, _bottom_row), _hat("h", 0, _bottom_row)], [])

	assert_eq(GridFixture.describe(first.active_grid), GridFixture.describe(second.active_grid))
	assert_eq(GridFixture.describe(first.storage_grid), GridFixture.describe(second.storage_grid))


# Zusätze: Fälle ohne TS-Vorlage


func test_an_overlapping_storage_item_moves_to_a_free_spot_in_the_storage() -> void:
	var repaired := _repair([], [_hat("first", 0, 0), _hat("second", 1, 1)])

	assert_eq(repaired.active_grid.size(), 0, "ein Lager-Item landet nie im aktiven Raster")
	assert_eq(_instance_ids(repaired), ["first", "second"] as Array[String])
	assert_true(
		(
			InventoryGrid
			. validate_grid_layout(
				repaired.storage_grid,
				_content.inventory_grid_config.storage_grid_size,
				_content.get_equipment_shapes_by_item_id()
			)
			. is_ok
		)
	)


func test_a_displaced_item_keeps_its_instance_and_item_id() -> void:
	var repaired := _repair([_boots("crafted-7", 0, _bottom_row)], [])

	assert_eq(repaired.active_grid[0].instance_id, "crafted-7")
	assert_eq(repaired.active_grid[0].item_id, "copper_boots")


func test_an_item_that_fits_nowhere_stays_unchanged_at_the_end_of_the_storage() -> void:
	# Beide Raster sind 2 x 2 und mit je einem Helm (2 x 2) voll. Der zweite Helm im aktiven Raster
	# liegt auf dem ersten, hat also nirgends Platz und bleibt, wie er ist.
	var content := ContentFixture.build_content()
	content.inventory_grid_config.active_grid_size = Vector2i(2, 2)
	content.inventory_grid_config.storage_grid_size = Vector2i(2, 2)
	var active_entries: Array[GridItemEntry] = [_hat("first", 0, 0), _hat("second", 0, 0)]
	var storage_entries: Array[GridItemEntry] = [_hat("stored", 0, 0)]

	var repaired := InventoryGrid.repair_grid_layouts(
		GridLayouts.create(active_entries, storage_entries), content
	)

	assert_eq(GridFixture.describe(repaired.active_grid), ["first:iron_hat@0,0/0"])
	assert_eq(
		GridFixture.describe(repaired.storage_grid),
		["stored:iron_hat@0,0/0", "second:iron_hat@0,0/0"]
	)


func test_an_active_item_without_space_lands_at_the_first_free_spot_of_the_storage() -> void:
	# Aktives Raster voll, das L ragt unten heraus: Es zieht auf den ersten freien Platz im Lager
	# (oben links), bleibt also nicht an seiner alten Stelle (Spalte 0, unterste Zeile) liegen.
	var active_entries: Array[GridItemEntry] = []
	for row in range(0, _active_size.y - 1, 2):
		for column in range(0, _active_size.x - 1, 2):
			active_entries.append(_hat("h-%d-%d" % [column, row], column, row))
	active_entries.append(_boots("b", 0, _bottom_row))

	var repaired := _repair(active_entries, [])

	assert_eq(GridFixture.describe(repaired.storage_grid), ["b:copper_boots@0,0/0"])
