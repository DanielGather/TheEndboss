extends GutTest

# Portiert aus ownedItems.test.ts (TheIdle), 4 Tests.
#
# Unterschied zur Referenz: `countItemsInGrids(...grids)` nimmt dort beliebig viele Raster. Hier
# sind es genau die zwei, die es gibt: das aktive Raster und das Lager. Der Aufruf ohne Raster
# (`countItemsInGrids()`) entfällt deshalb; ein leeres Raster bleibt möglich.


func _entry(instance_id: String, item_id: String) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, 0, 0, 0)


func _grid(entries: Array[GridItemEntry]) -> Array[GridItemEntry]:
	return entries


func test_it_returns_an_empty_count_for_empty_grids() -> void:
	var counts := OwnedItems.count_items_in_grids(_grid([]), _grid([]))

	assert_eq(counts, {})


func test_it_counts_every_instance_of_an_item() -> void:
	var storage := _grid(
		[_entry("a", "iron_hat"), _entry("b", "iron_hat"), _entry("c", "copper_boots")]
	)

	var counts := OwnedItems.count_items_in_grids(_grid([]), storage)

	assert_eq(counts, {"iron_hat": 2, "copper_boots": 1})


func test_it_adds_the_active_grid_and_the_storage_together() -> void:
	var active := _grid([_entry("a", "iron_hat")])
	var storage := _grid([_entry("b", "iron_hat"), _entry("c", "copper_legs")])

	var counts := OwnedItems.count_items_in_grids(active, storage)

	assert_eq(counts, {"iron_hat": 2, "copper_legs": 1})


func test_it_leaves_out_items_that_are_in_no_grid() -> void:
	var counts := OwnedItems.count_items_in_grids(_grid([_entry("a", "iron_hat")]), _grid([]))

	assert_false(counts.has("copper_boots"))
