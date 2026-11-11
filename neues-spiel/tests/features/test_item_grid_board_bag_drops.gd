extends BagUiTestCase

# Neu (PRD Inventar 4.2 bis 4.4): Ablegen auf Taschen und Stapel im Raster. Das Item auf einer
# Tasche wird hineingelegt (blaue Vorschau, rot wenn es nicht geht), ein Stapel auf einem Stapel
# desselben Materials zusammengelegt, und das Raster im Fenster einer Tasche nimmt Items an wie das
# Lager. Die Anzeige der Items und die Klicks stehen in test_item_grid_board_bags.gd; Spielstand und
# Hilfen in `BagUiTestCase`.

# Ablegen auf eine Tasche


func test_the_preview_over_a_bag_is_blue_when_the_item_fits() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var can_drop := board._can_drop_data(pointer_at(10.5, 3.5), drag_data_of(STARTER_HAT))

	assert_true(can_drop)
	assert_true(board.is_preview_valid())
	assert_eq(board.get_preview_color(), ui_config.preview_transfer_color)
	assert_eq(board.get_preview_cells().size(), 9, "die Zellen der ganzen Tasche")


func test_the_preview_over_a_bag_is_red_when_the_filter_refuses_the_item() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var can_drop := board._can_drop_data(pointer_at(6.5, 2.5), drag_data_of(STARTER_HAT))

	assert_false(can_drop, "der Erzbeutel nimmt keinen Helm")
	assert_eq(board.get_preview_color(), ui_config.preview_invalid_color)


func test_dropping_an_item_on_a_bag_puts_it_in_and_names_the_bag() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)

	board._drop_data(pointer_at(10.5, 3.5), drag_data_of(STARTER_HAT))

	assert_eq(GameState.save_data.holdings.find_container_id(STARTER_HAT), PACK)
	assert_signal_emitted_with_parameters(board, "toast_requested", ["→ Lederrucksack"])
	assert_signal_not_emitted(board, "move_rejected")


func test_dropping_an_item_a_bag_refuses_reports_the_reason() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)

	board._drop_data(pointer_at(6.5, 2.5), drag_data_of(STARTER_HAT))

	assert_eq(GameState.save_data.holdings.find_container_id(STARTER_HAT), ContainerIds.STORAGE)
	assert_signal_emitted_with_parameters(
		board, "move_rejected", ["Dieses Fach nimmt das Item nicht an."]
	)


func test_a_bag_dropped_on_a_bag_that_does_not_name_it_is_refused() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var can_drop := board._can_drop_data(pointer_at(6.5, 2.5), drag_data_of(PACK))

	assert_false(can_drop, "der Rucksack passt nicht in den Erzbeutel")


func test_the_ore_bag_dropped_on_the_backpack_is_accepted() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var can_drop := board._can_drop_data(pointer_at(10.5, 3.5), drag_data_of(BAG))

	assert_true(can_drop, "der Erzbeutel darf in den Rucksack")


# Zusammenlegen


func test_a_stack_dropped_on_a_stack_of_the_same_material_merges_with_a_blue_preview() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var can_drop := board._can_drop_data(pointer_at(7.5, 5.5), drag_data_of(ORE_A))

	assert_true(can_drop)
	assert_eq(board.get_preview_color(), ui_config.preview_transfer_color)
	assert_eq(describe_cells(board.get_preview_cells()), "7,5")


func test_dropping_a_stack_on_a_stack_merges_and_says_when_not_everything_fit() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)

	board._drop_data(pointer_at(7.5, 5.5), drag_data_of(ORE_A))

	var holdings := GameState.save_data.holdings
	assert_eq(holdings.find_entry(ORE_B).count, 50)
	assert_eq(holdings.find_entry(ORE_A).count, 20)
	assert_signal_emitted_with_parameters(board, "toast_requested", ["Nicht alles passte hinein"])


func test_a_stack_dropped_on_a_free_cell_moves_with_its_count() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	board._drop_data(pointer_at(2.5, 8.5), drag_data_of(ORE_A))

	var moved := GameState.save_data.holdings.find_entry(ORE_A)
	assert_eq(moved.get_position(), Vector2i(2, 8))
	assert_eq(moved.count, 30)


# Das Raster einer Tasche


func test_an_item_dropped_in_the_board_of_a_bag_lies_at_that_cell_in_the_bag() -> void:
	start_with_bags()
	var board := build_bag_board(PACK)

	board._drop_data(pointer_at(3.5, 3.5), drag_data_of(STARTER_HAT))

	var entries := GameState.save_data.holdings.get_bag_entries(PACK)
	assert_eq(find_entry(entries, STARTER_HAT).get_position(), Vector2i(3, 3))


func test_an_item_from_a_bag_can_be_dragged_into_the_storage() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	board._drop_data(pointer_at(8.5, 8.5), bag_drag_data_of(PACK_RING, PACK))

	assert_eq(GameState.save_data.holdings.find_container_id(PACK_RING), ContainerIds.STORAGE)
	assert_eq(GameState.save_data.holdings.get_bag_entries(PACK).size(), 0)


func test_the_active_grid_refuses_a_bag_and_material() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_false(board._can_drop_data(pointer_at(3.5, 3.5), drag_data_of(BAG)))
	assert_false(board._can_drop_data(pointer_at(3.5, 3.5), drag_data_of(ORE_A)))
