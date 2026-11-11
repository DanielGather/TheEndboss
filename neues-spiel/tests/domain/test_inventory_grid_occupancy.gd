extends GutTest

# Neu (PRD Inventar 3.1, "Belegt X / Y Felder"): `InventoryGrid.count_occupied_cells` zählt die
# Zellen der Formen. Erwartete Werte von Hand aus den Formen: iron_hat "XX","XX" = 4 Zellen,
# iron_shoulders "XXX" = 3, copper_ring "X" = 1.

var _game_content: GameContent


func before_all() -> void:
	_game_content = SaveFixture.load_content()


func _count(entries: Array[GridItemEntry]) -> int:
	return InventoryGrid.count_occupied_cells(
		entries, _game_content.get_equipment_shapes_by_item_id()
	)


func test_an_empty_grid_has_no_occupied_cells() -> void:
	assert_eq(_count([] as Array[GridItemEntry]), 0)


func test_the_cells_of_all_shapes_add_up() -> void:
	var entries: Array[GridItemEntry] = [
		GridItemEntry.create("a", "iron_hat", 0, 0, 0),
		GridItemEntry.create("b", "iron_shoulders", 4, 0, 0),
		GridItemEntry.create("c", "copper_ring", 0, 4, 0),
	]

	assert_eq(_count(entries), 8)


func test_rotation_does_not_change_the_count() -> void:
	var upright: Array[GridItemEntry] = [GridItemEntry.create("a", "iron_shoulders", 0, 0, 0)]
	var turned: Array[GridItemEntry] = [GridItemEntry.create("a", "iron_shoulders", 0, 0, 1)]

	assert_eq(_count(upright), _count(turned))


func test_an_item_without_a_shape_is_not_counted() -> void:
	var entries: Array[GridItemEntry] = [GridItemEntry.create("a", "no_such_item", 0, 0, 0)]

	assert_eq(_count(entries), 0)
