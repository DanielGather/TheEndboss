extends GutTest

# Neu (Daniel 23.11.2026): Rahmen belegen außerhalb des aktiven Rasters ihre Bonusfläche. Ein Item,
# das in einem alten Spielstand in der Mitte eines Rahmens liegt, wird beim Laden umgelegt; es geht
# nichts verloren. Formen aus game_content.tres: Fassung (copper_setting_frame) ".X." / "XOX" /
# ".X." mit der Fläche bei (1, 1), Kupferring 1 Feld, Lederrucksack innen 5 x 5 (nimmt Rahmen und
# Schmuck an).

const FRAME := "copper_setting_frame"
const RING := "copper_ring"
const BACKPACK := "bag_leather_backpack"

var _content: GameContent


func before_all() -> void:
	_content = load("res://src/config/game_content.tres") as GameContent


func _entry(instance_id: String, item_id: String, column: int, row: int) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, column, row, 0)


func test_a_ring_inside_a_stored_frame_moves_away_in_the_storage() -> void:
	var layouts := GridLayouts.create(
		[], [_entry("frame-1", FRAME, 0, 0), _entry("ring-1", RING, 1, 1)]
	)

	var repaired := InventoryGrid.repair_grid_layouts(layouts, _content)

	var ring_entry: GridItemEntry = null
	for entry in repaired.storage_grid:
		if entry.instance_id == "ring-1":
			ring_entry = entry
	assert_not_null(ring_entry)
	assert_ne(ring_entry.get_position(), Vector2i(1, 1))


func test_a_ring_inside_a_frame_in_a_backpack_moves_to_the_storage() -> void:
	var bag_entries: Array[GridItemEntry] = [
		_entry("frame-1", FRAME, 0, 0), _entry("ring-1", RING, 1, 1)
	]
	var holdings := ItemHoldings.create([], [_entry("bag-1", BACKPACK, 0, 0)]).with_bag_entries(
		"bag-1", bag_entries
	)

	var repaired := InventoryGrid.repair_containers(holdings, _content)

	assert_eq(repaired.find_container_id("ring-1"), ContainerIds.STORAGE)
	assert_eq(repaired.find_container_id("frame-1"), "bag-1")


func test_containers_without_conflicts_stay_the_same_object() -> void:
	var holdings := ItemHoldings.create([], [_entry("bag-1", BACKPACK, 0, 0)]).with_bag_entries(
		"bag-1", [_entry("frame-1", FRAME, 0, 0), _entry("ring-1", RING, 0, 0)]
	)

	assert_same(InventoryGrid.repair_containers(holdings, _content), holdings)
