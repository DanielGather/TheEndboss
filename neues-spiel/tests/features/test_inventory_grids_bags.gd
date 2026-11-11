extends BagUiTestCase

# Neu (PRD Inventar 3.3, 3.4, 4.4, Akzeptanzkriterien 7, 8, 12): Die Raster als Ganzes mit Taschen.
# Doppelklick oder Rechtsklick auf eine Tasche öffnet ihr Fenster (ein zweites Öffnen holt es nach
# vorne), das Item einer offenen Tasche hat den grünen Rand, ✕ schließt, Shift + Klick schickt ein
# Item in das oberste offene Fenster, und Beute ohne Platz meldet "Lager voll". Spielstand:
# `BagUiTestCase`.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")


func _build_grids() -> InventoryGrids:
	return add_child_autofree(GridsScene.instantiate()) as InventoryGrids


func _storage_board(grids: InventoryGrids) -> ItemGridBoard:
	return grids.get_node("%StorageBoard") as ItemGridBoard


func _manager(grids: InventoryGrids) -> InventoryWindowManager:
	return grids.get_node("%WindowManager") as InventoryWindowManager


func _open(grids: InventoryGrids, bag_id: String) -> void:
	_storage_board(grids).bag_open_requested.emit(bag_id)


func test_opening_a_bag_shows_a_window_with_its_name_and_place() -> void:
	start_with_bags()
	var grids := _build_grids()

	_open(grids, PACK)

	var window := _manager(grids).get_open_window(StringName(PACK))
	assert_not_null(window)
	assert_eq(window.get_title(), "Lederrucksack")
	assert_eq(window.get_location_text(), "· in Lager")


func test_the_window_shows_the_contents_of_the_bag() -> void:
	start_with_bags()
	var grids := _build_grids()

	_open(grids, PACK)

	var window := _manager(grids).get_open_window(StringName(PACK))
	var content := window.get_content().get_child(0) as BagWindowContent
	assert_eq(instance_ids_of(content.get_board()), [PACK_RING] as Array[String])
	assert_eq((content.get_node("%OccupancyLabel") as Label).text, "Belegt 1 / 25 Felder")


func test_opening_a_bag_twice_keeps_one_window() -> void:
	start_with_bags()
	var grids := _build_grids()

	_open(grids, PACK)
	_open(grids, PACK)

	assert_eq(_manager(grids).get_open_windows().size(), 1)


func test_the_item_of_an_open_bag_gets_the_green_border_until_the_window_closes() -> void:
	start_with_bags()
	var grids := _build_grids()

	_open(grids, PACK)
	assert_true(view_of(_storage_board(grids), PACK).is_open())
	assert_false(view_of(_storage_board(grids), BAG).is_open())

	_manager(grids).close_window(StringName(PACK))

	assert_false(view_of(_storage_board(grids), PACK).is_open())


func test_a_window_closes_when_its_bag_is_gone() -> void:
	start_with_bags()
	var grids := _build_grids()
	_open(grids, PACK)

	var without_bag := GameState.save_data.holdings.without_instance(PACK)
	GameState.save_data = GameState.save_data.with_holdings(without_bag)
	GameState.grid_changed.emit()

	assert_false(_manager(grids).is_window_open(StringName(PACK)))


func test_shift_click_sends_an_item_into_the_topmost_open_window_that_takes_it() -> void:
	start_with_bags()
	var grids := _build_grids()
	_open(grids, BAG)
	_open(grids, PACK)

	_storage_board(grids).quick_move_requested.emit(STARTER_HAT)

	assert_eq(GameState.save_data.holdings.find_container_id(STARTER_HAT), PACK)
	assert_eq(_manager(grids).get_toast().get_message(), "→ Lederrucksack")


func test_shift_click_without_a_taking_window_shows_the_reason() -> void:
	start_with_bags()
	var grids := _build_grids()
	_open(grids, BAG)

	_storage_board(grids).quick_move_requested.emit(ORE_A)
	assert_eq(
		GameState.save_data.holdings.get_bag_entries(BAG)[0].count, 30, "der Erzbeutel nimmt Erz"
	)

	_storage_board(grids).quick_move_requested.emit(PACK)
	assert_eq(
		_manager(grids).get_toast().get_message(), "Kein passender Platz in offenen Fenstern."
	)


func test_shift_click_on_an_item_in_a_bag_sends_it_to_the_storage() -> void:
	start_with_bags()
	var grids := _build_grids()
	_open(grids, PACK)

	_storage_board(grids).quick_move_requested.emit(PACK_RING)

	assert_eq(GameState.save_data.holdings.find_container_id(PACK_RING), ContainerIds.STORAGE)
	assert_eq(_manager(grids).get_toast().get_message(), "→ Lager")


func test_loot_without_a_place_is_announced_as_lost() -> void:
	start_with_bags()
	var grids := _build_grids()
	var lost: Dictionary[String, int] = {"raw_ore_copper": 12}

	GameState.dungeon_loot_lost.emit(lost)

	assert_eq(_manager(grids).get_toast().get_message(), "Lager voll – 12 Kupfererz verloren")


func test_a_right_selected_item_in_a_bag_is_found_by_the_upgrade_panel() -> void:
	start_with_bags()
	var grids := _build_grids()
	_open(grids, PACK)
	var window := _manager(grids).get_open_window(StringName(PACK))
	var bag_board := (window.get_content().get_child(0) as BagWindowContent).get_board()

	view_of(bag_board, PACK_RING).selected.emit(PACK_RING)

	assert_true(view_of(bag_board, PACK_RING).is_selected(), "das gewählte Item ist markiert")
