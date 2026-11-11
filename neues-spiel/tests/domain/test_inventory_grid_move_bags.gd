extends GutTest

# Neu (PRD Inventar 4.2): `plan_grid_move` verschiebt seit den Taschen auch in und aus dem
# Innenraster einer Tasche und zwischen Taschen. Der Filter des Ziels entscheidet (nur Ausrüstung im
# aktiven Raster, keine Tasche in einer Tasche), ein Stapel behält seine Stückzahl. Die Fälle der
# zwei Raster stehen in test_inventory_grid_move.gd. Die echten Taschen (`game_content.tres`):
# Erzbeutel innen 5 x 4 (nur Material), Lederrucksack innen 5 x 5 (Material, Ausrüstung, Schmuck,
# Rahmen).

const ORE_BAG: String = "ore-bag"
const BACKPACK: String = "backpack"

var _content: GameContent
var _holdings: ItemHoldings


func before_all() -> void:
	_content = SaveFixture.load_content()


func before_each() -> void:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create(ORE_BAG, "bag_ore", 0, 0, 0),
		GridItemEntry.create(BACKPACK, "bag_leather_backpack", 3, 0, 0),
		GridItemEntry.create("hat", "iron_hat", 0, 3, 0),
		GridItemEntry.create("ore", "raw_ore_copper", 4, 3, 0, false, 30),
	]
	var pack_entries: Array[GridItemEntry] = [
		GridItemEntry.create("boots", "copper_boots", 1, 1, 0)
	]
	_holdings = ItemHoldings.create([], storage).with_bag_entries(BACKPACK, pack_entries)


func _plan(move: GridMove) -> Outcome:
	return InventoryGrid.plan_grid_move(_holdings, move, _content)


func _into_bag(instance_id: String, bag_id: String, column: int, row: int) -> GridMove:
	return GridMove.create_in_bag(instance_id, bag_id, GridFixture.placement(column, row))


func test_an_item_moves_from_the_storage_into_a_bag_at_the_chosen_cell() -> void:
	var result := _plan(_into_bag("hat", BACKPACK, 3, 3))

	assert_true(result.is_ok, result.code)
	var plan := result as GridMovePlan
	assert_eq(
		GridFixture.describe(plan.resulting_holdings.get_bag_entries(BACKPACK)),
		["boots:copper_boots@1,1/0", "hat:iron_hat@3,3/0"]
	)
	assert_eq(plan.resulting_holdings.find_container_id("hat"), BACKPACK)
	assert_eq(plan.resulting_holdings.storage_grid.size(), 3)


func test_an_item_moves_out_of_a_bag_into_the_storage() -> void:
	var move := GridMove.create("boots", GridLayouts.GridName.STORAGE, GridFixture.placement(6, 6))

	var result := _plan(move)

	assert_true(result.is_ok, result.code)
	var plan := result as GridMovePlan
	assert_eq(plan.resulting_holdings.find_container_id("boots"), ContainerIds.STORAGE)
	assert_eq(plan.resulting_holdings.get_bag_entries(BACKPACK).size(), 0)


func test_an_item_moves_inside_its_bag() -> void:
	var result := _plan(_into_bag("boots", BACKPACK, 0, 0))

	assert_true(result.is_ok, result.code)
	assert_eq(
		GridFixture.describe((result as GridMovePlan).resulting_holdings.get_bag_entries(BACKPACK)),
		["boots:copper_boots@0,0/0"]
	)


func test_a_stack_keeps_its_count_when_it_moves() -> void:
	var result := _plan(_into_bag("ore", ORE_BAG, 2, 1))

	assert_true(result.is_ok, result.code)
	var moved := (result as GridMovePlan).resulting_holdings.find_entry("ore")
	assert_eq(moved.count, 30)
	assert_eq(moved.get_position(), Vector2i(2, 1))


func test_the_filter_of_the_target_decides() -> void:
	assert_eq(_plan(_into_bag("hat", ORE_BAG, 0, 0)).code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)
	assert_eq(
		(
			_plan(
				GridMove.create(ORE_BAG, GridLayouts.GridName.ACTIVE, GridFixture.placement(0, 0))
			)
			. code
		),
		ErrorCodes.GRID_CONTAINER_REJECTS_ITEM,
		"eine Tasche kommt nicht ins aktive Raster"
	)
	assert_eq(
		(
			_plan(GridMove.create("ore", GridLayouts.GridName.ACTIVE, GridFixture.placement(0, 0)))
			. code
		),
		ErrorCodes.GRID_CONTAINER_REJECTS_ITEM,
		"Material kommt nicht ins aktive Raster"
	)


func test_the_backpack_does_not_go_into_the_ore_bag() -> void:
	assert_eq(
		_plan(_into_bag(BACKPACK, ORE_BAG, 0, 0)).code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM
	)


func test_the_ore_bag_goes_into_the_backpack_it_is_named_by() -> void:
	var outcome := _plan(_into_bag(ORE_BAG, BACKPACK, 3, 3))

	assert_true(outcome.is_ok, outcome.code)


func test_a_cell_outside_the_bag_or_on_another_item_is_refused() -> void:
	assert_eq(_plan(_into_bag("hat", BACKPACK, 4, 4)).code, ErrorCodes.GRID_OUT_OF_BOUNDS)
	assert_eq(_plan(_into_bag("hat", BACKPACK, 0, 0)).code, ErrorCodes.GRID_OVERLAP)


func test_an_unknown_bag_is_refused() -> void:
	assert_eq(_plan(_into_bag("hat", "no-bag", 0, 0)).code, ErrorCodes.GRID_UNKNOWN_CONTAINER)


func test_moving_a_bag_in_the_storage_keeps_its_contents() -> void:
	var move := GridMove.create(BACKPACK, GridLayouts.GridName.STORAGE, GridFixture.placement(8, 8))

	var result := _plan(move)

	assert_true(result.is_ok, result.code)
	var plan := result as GridMovePlan
	assert_eq(plan.resulting_holdings.find_entry(BACKPACK).get_position(), Vector2i(8, 8))
	assert_eq(plan.resulting_holdings.get_bag_entries(BACKPACK).size(), 1)


func test_the_move_does_not_change_the_holdings_it_was_given() -> void:
	_plan(_into_bag("hat", BACKPACK, 3, 3))

	assert_eq(_holdings.find_container_id("hat"), ContainerIds.STORAGE)
	assert_eq(_holdings.get_bag_entries(BACKPACK).size(), 1)


func test_a_move_names_its_target_container() -> void:
	assert_eq(_into_bag("hat", BACKPACK, 0, 0).get_target_container_id(), BACKPACK)
	assert_eq(
		(
			GridMove
			. create("hat", GridLayouts.GridName.ACTIVE, GridFixture.placement(0, 0))
			. get_target_container_id()
		),
		ContainerIds.ACTIVE
	)
	assert_eq(
		(
			GridMove
			. create("hat", GridLayouts.GridName.STORAGE, GridFixture.placement(0, 0))
			. get_target_container_id()
		),
		ContainerIds.STORAGE
	)
