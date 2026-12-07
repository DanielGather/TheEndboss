extends BagUiTestCase

# Die Schmiede als Item im Lager (PRD Inventar 5.3). Seit dem Item-Umbau (PRD Item-Affixe 5,
# 06.12.2026) stellt sie nichts mehr her: Doppelklick öffnet ihr Fenster mit der Werkbank (PRD
# Item-Umschmieden 7, Etappe 4), den zwei Fächern, einer Infozeile und den Knöpfen zum Einfüllen
# und Leeren. Ein Stück kommt per Rechtsklick oder Hineinziehen in die Werkbank und bleibt dabei
# liegen, wo es ist (PRD A2). Spielstand: die Schmiede "forge-1" im Lager
# bei 6,2 (3 x 3), dazu `start_with_forge`.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const STATION: String = "forge-1"
const INPUT: String = "forge-1/ingots"
const OUTPUT: String = "forge-1/output"


func start_with_forge(
	ingots: Array = [], loose: Dictionary[String, int] = {}, output: Array[GridItemEntry] = []
) -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(STATION, "station_forge", 6, 2, 0))
	var holdings := base.holdings.with_storage_grid(storage)
	holdings = holdings.with_container_entries(INPUT, _stacks("in", ingots))
	holdings = holdings.with_container_entries(OUTPUT, output)
	holdings = SaveFixture.holdings_with(loose, game_content, holdings)
	start_game_with(base.with_holdings(holdings))


func _stacks(prefix: String, stacks: Array) -> Array[GridItemEntry]:
	var entries: Array[GridItemEntry] = []
	for stack_index in stacks.size():
		entries.append(
			GridItemEntry.create(
				"%s-%d" % [prefix, stack_index],
				stacks[stack_index][0],
				stack_index % 2,
				stack_index / 2,
				0,
				false,
				stacks[stack_index][1]
			)
		)
	return entries


func _build_grids() -> InventoryGrids:
	return add_child_autofree(GridsScene.instantiate()) as InventoryGrids


func _manager(grids: InventoryGrids) -> InventoryWindowManager:
	return grids.get_node("%WindowManager") as InventoryWindowManager


func _open_forge(grids: InventoryGrids) -> ForgeWindowContent:
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(STATION)
	var window := _manager(grids).get_open_window(StringName(STATION))
	return window.get_content().get_child(0) as ForgeWindowContent


func _button(content: ForgeWindowContent, button_name: String) -> Button:
	return content.get_node("%" + button_name) as Button


func test_the_forge_shows_the_marker_and_opens_a_window_with_two_compartments() -> void:
	start_with_forge()
	var board := build_board(GridLayouts.GridName.STORAGE)
	assert_eq(view_of(board, STATION).marker_text, "⚒")
	var grids := _build_grids()

	var content := _open_forge(grids)

	assert_eq(_manager(grids).get_open_window(StringName(STATION)).get_title(), "Schmiede")
	var container_ids: Array[String] = []
	for compartment_board in content.get_boards():
		container_ids.append(compartment_board.get_container_id())
	assert_eq(container_ids, [INPUT, OUTPUT] as Array[String])


func test_an_empty_forge_points_to_the_workbench() -> void:
	start_with_forge()

	var content := _open_forge(_build_grids())

	assert_eq(
		(content.get_node("%InfoLabel") as Label).text,
		"Ausrüstung fällt im Dungeon. In der Werkbank schmiedest du sie um."
	)
	assert_null(content.get_node_or_null("%ForgeButton"), "nichts wird mehr geschmiedet")
	assert_null(content.get_node_or_null("%PickRecipeButton"))


func test_the_info_line_counts_the_ingots_in_the_forge() -> void:
	start_with_forge([["ingot_copper", 7]])

	var content := _open_forge(_build_grids())

	assert_eq((content.get_node("%InfoLabel") as Label).text, "In der Schmiede: 7 Barren")


func test_the_fill_button_takes_the_ingots_from_the_storage() -> void:
	start_with_forge([], {"ingot_copper": 12})
	var grids := _build_grids()
	var content := _open_forge(grids)

	_button(content, "FillButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "12 Barren eingefüllt")
	assert_eq(SmelterFixture.count_in(GameState.save_data.holdings, INPUT, "ingot_copper"), 12)


func test_the_empty_button_moves_a_piece_into_the_storage() -> void:
	var output: Array[GridItemEntry] = [GridItemEntry.create("loot-0", "gear_ring", 0, 0, 0)]
	start_with_forge([], {}, output)
	var grids := _build_grids()
	var content := _open_forge(grids)

	_button(content, "EmptyButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "1 Stück ins Lager")
	assert_eq(GameState.save_data.holdings.get_container_entries(OUTPUT).size(), 0)
	assert_eq(GameState.save_data.holdings.find_container_id("loot-0"), ContainerIds.STORAGE)
	assert_true(_button(content, "EmptyButton").disabled)


func test_a_disabled_empty_button_names_its_reason() -> void:
	start_with_forge()

	var content := _open_forge(_build_grids())

	assert_true(_button(content, "EmptyButton").disabled)
	assert_eq(_button(content, "EmptyButton").tooltip_text, "Das Fertig-Fach ist leer")


func _start_with_forge_and_crypt_hat() -> void:
	start_with_forge()
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "gear_head", 0, 0, 0)]
	var save := GameState.save_data.with_active_grid(active)
	start_game_with(SaveFixture.with_affixes(save, HAT, WorkbenchTestCase.crypt_hat()))


func _workbench(content: ForgeWindowContent) -> WorkbenchPanel:
	return content.get_node("%Workbench") as WorkbenchPanel


func test_a_right_click_puts_the_piece_into_the_workbench() -> void:
	_start_with_forge_and_crypt_hat()
	var grids := _build_grids()
	var content := _open_forge(grids)

	(grids.get_node("%ActiveBoard") as ItemGridBoard).item_selected.emit(HAT)

	assert_eq(_workbench(content).get_piece_id(), HAT)


func test_a_piece_dropped_on_the_workbench_is_chosen_and_stays_where_it_is() -> void:
	_start_with_forge_and_crypt_hat()
	var content := _open_forge(_build_grids())
	var slot := _workbench(content).get_piece_slot()

	assert_true(slot._can_drop_data(Vector2.ZERO, drag_data_of(HAT)))
	slot._drop_data(Vector2.ZERO, drag_data_of(HAT))

	assert_eq(_workbench(content).get_piece_id(), HAT)
	assert_eq(GameState.save_data.holdings.find_container_id(HAT), ContainerIds.ACTIVE)


func test_the_workbench_does_not_take_a_station() -> void:
	_start_with_forge_and_crypt_hat()
	var content := _open_forge(_build_grids())

	var slot := _workbench(content).get_piece_slot()

	assert_false(slot._can_drop_data(Vector2.ZERO, drag_data_of(STATION)))
