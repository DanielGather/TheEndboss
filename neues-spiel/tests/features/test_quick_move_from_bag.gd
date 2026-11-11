extends BagUiTestCase

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")


func test_shift_click_on_a_stack_inside_a_bag() -> void:
	start_with_bags()
	var holdings := GameState.save_data.holdings
	var entries: Array[GridItemEntry] = [
		GridItemEntry.create("bag-ore-1", "raw_ore_copper", 0, 0, 0, false, 12)
	]
	GameState.save_data = GameState.save_data.with_holdings(holdings.with_bag_entries(BAG, entries))
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(BAG)
	var window := (grids.get_node("%WindowManager") as InventoryWindowManager).get_open_window(
		StringName(BAG)
	)
	var board := (window.get_content().get_child(0) as BagWindowContent).get_board()

	view_of(board, "bag-ore-1").quick_move_requested.emit("bag-ore-1")

	assert_eq(GameState.save_data.holdings.find_container_id("bag-ore-1"), "")
	assert_eq(GameState.save_data.holdings.count_of("raw_ore_copper"), 82)
