extends BagUiTestCase

# Neu (PRD Inventar 5.1, 5.2, Akzeptanzkriterien 15, 16): Der Schmelzofen als Item im Lager. Er hat
# die Marke ⚒ und das Streifenmuster, Doppelklick oder Rechtsklick öffnet sein Fenster mit den drei
# Fächern, der Infozeile und den vier Knöpfen, und Shift + Klick schickt Erz in sein offenes
# Fenster. Spielstand: der Ofen "smelter-1" im Lager bei 6,2 (4 x 3), dazu `start_with_smelter`.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const STATION: String = "smelter-1"
const INPUT: String = "smelter-1/input"
const ADDITIVE: String = "smelter-1/additive"
const OUTPUT: String = "smelter-1/output"


## Ein neuer Charakter mit dem Ofen im Lager; Erz, Kohle und Barren in den Fächern oder lose.
func start_with_smelter(
	input: Array = [], additive: Array = [], output: Array = [], loose: Dictionary[String, int] = {}
) -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(STATION, "station_smelter", 6, 2, 0))
	var holdings := base.holdings.with_storage_grid(storage)
	holdings = holdings.with_container_entries(INPUT, _stacks("in", input))
	holdings = holdings.with_container_entries(ADDITIVE, _stacks("add", additive))
	holdings = holdings.with_container_entries(OUTPUT, _stacks("out", output))
	holdings = SaveFixture.holdings_with(loose, game_content, holdings)
	start_game_with(base.with_holdings(holdings))


func _stacks(prefix: String, stacks: Array) -> Array[GridItemEntry]:
	var entries: Array[GridItemEntry] = []
	for stack_index in stacks.size():
		entries.append(
			GridItemEntry.create(
				"%s-%d" % [prefix, stack_index],
				stacks[stack_index][0],
				stack_index % 3,
				stack_index / 3,
				0,
				false,
				stacks[stack_index][1]
			)
		)
	return entries


func _build_grids() -> InventoryGrids:
	return add_child_autofree(GridsScene.instantiate()) as InventoryGrids


func _storage_board(grids: InventoryGrids) -> ItemGridBoard:
	return grids.get_node("%StorageBoard") as ItemGridBoard


func _manager(grids: InventoryGrids) -> InventoryWindowManager:
	return grids.get_node("%WindowManager") as InventoryWindowManager


func _open_smelter(grids: InventoryGrids) -> SmelterWindowContent:
	_storage_board(grids).bag_open_requested.emit(STATION)
	var window := _manager(grids).get_open_window(StringName(STATION))
	return window.get_content().get_child(0) as SmelterWindowContent


func _label_text(content: SmelterWindowContent, label_name: String) -> String:
	return (content.get_node("%" + label_name) as Label).text


func _button(content: SmelterWindowContent, button_name: String) -> Button:
	return content.get_node("%" + button_name) as Button


# Das Item im Lager


func test_the_smelter_shows_the_marker_the_stripes_and_the_hint_to_open() -> void:
	start_with_smelter()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var station_view := view_of(board, STATION)

	assert_eq(station_view.marker_text, "⚒")
	assert_true(station_view.has_stripes)
	assert_has(station_view.hint_tooltip_lines, "Doppelklick oder Rechtsklick öffnet")


func test_a_right_click_and_a_double_click_ask_to_open_the_smelter() -> void:
	start_with_smelter()
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)

	view_of(board, STATION).selected.emit(STATION)
	view_of(board, STATION).activated.emit(STATION)

	assert_signal_emit_count(board, "bag_open_requested", 2)
	assert_signal_not_emitted(board, "item_selected")


# Das Fenster


func test_opening_the_smelter_shows_a_window_with_three_compartments() -> void:
	start_with_smelter()
	var grids := _build_grids()

	var content := _open_smelter(grids)

	var window := _manager(grids).get_open_window(StringName(STATION))
	assert_eq(window.get_title(), "Schmelzofen")
	var container_ids: Array[String] = []
	for compartment_board in content.get_boards():
		container_ids.append(compartment_board.get_container_id())
	assert_eq(container_ids, [INPUT, ADDITIVE, OUTPUT] as Array[String])


func test_the_item_of_the_open_smelter_gets_the_green_border() -> void:
	start_with_smelter()
	var grids := _build_grids()

	_open_smelter(grids)

	assert_true(view_of(_storage_board(grids), STATION).is_open())


func test_the_info_line_says_what_the_furnace_would_make() -> void:
	start_with_smelter([["raw_ore_copper", 50], ["raw_ore_copper", 7]], [["glow_coal", 2]])
	var grids := _build_grids()

	var content := _open_smelter(grids)

	assert_eq(_label_text(content, "InfoLabel"), "Im Ofen: 57 Erz, 2 Kohle → ergibt 6 Barren")
	assert_eq(
		_label_text(content, "RuleLabel"),
		"10 Erz = 1 Barren · mit Glutkohle nur 7 Erz (1 Kohle pro Barren)"
	)


func test_an_empty_furnace_has_disabled_smelt_and_empty_buttons() -> void:
	start_with_smelter()
	var grids := _build_grids()

	var content := _open_smelter(grids)

	assert_true(_button(content, "SmeltOneButton").disabled)
	assert_true(_button(content, "SmeltAllButton").disabled)
	assert_true(_button(content, "EmptyButton").disabled)
	assert_false(_button(content, "FillButton").disabled)


func test_the_fill_button_takes_the_ore_from_the_storage_and_says_how_much() -> void:
	start_with_smelter([], [], [], {"raw_ore_copper": 30})
	var grids := _build_grids()
	var content := _open_smelter(grids)

	_button(content, "FillButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "30 Erz eingefüllt")
	assert_eq(_label_text(content, "InfoLabel"), "Im Ofen: 30 Erz, 0 Kohle → ergibt 3 Barren")
	assert_false(_button(content, "SmeltAllButton").disabled)


func test_the_smelt_all_button_makes_the_ingots_without_xp() -> void:
	start_with_smelter([["raw_ore_copper", 30]])
	var grids := _build_grids()
	var content := _open_smelter(grids)

	_button(content, "SmeltAllButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "3 Barren geschmolzen")
	var holdings := GameState.save_data.holdings
	assert_eq(SmelterFixture.count_in(holdings, OUTPUT, "ingot_copper"), 3)
	assert_eq(GameState.save_data.skills.smelting.xp, 0, "keine Schmelz-XP mehr")
	assert_false(_button(content, "EmptyButton").disabled)


func test_the_smelt_one_button_makes_one_ingot() -> void:
	start_with_smelter([["raw_ore_copper", 30]])
	var grids := _build_grids()
	var content := _open_smelter(grids)

	_button(content, "SmeltOneButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "1 Barren geschmolzen")
	assert_eq(SmelterFixture.count_in(GameState.save_data.holdings, INPUT, "raw_ore_copper"), 20)


func test_a_full_output_says_so_after_the_smelting_stopped() -> void:
	var output: Array = [
		["ingot_copper", 20],
		["ingot_copper", 20],
		["ingot_copper", 20],
		["ingot_copper", 20],
		["ingot_copper", 20],
		["ingot_copper", 19]
	]
	start_with_smelter([["raw_ore_copper", 30]], [], output)
	var grids := _build_grids()
	var content := _open_smelter(grids)

	_button(content, "SmeltAllButton").pressed.emit()

	assert_eq(
		_manager(grids).get_toast().get_message(),
		"1 Barren geschmolzen · Ausgabe voll – erst leeren"
	)


func test_the_empty_button_moves_the_ingots_into_the_storage() -> void:
	start_with_smelter([], [], [["ingot_copper", 4]])
	var grids := _build_grids()
	var content := _open_smelter(grids)

	_button(content, "EmptyButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "4 Barren ins Lager")
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 4)
	assert_true(_button(content, "EmptyButton").disabled)


func test_the_fill_button_without_ore_shows_the_reason() -> void:
	start_with_smelter()
	var grids := _build_grids()
	var content := _open_smelter(grids)

	_button(content, "FillButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "Es gibt kein Erz zum Einfüllen.")


# Shift + Klick


func test_a_shift_click_sends_ore_into_the_open_smelter() -> void:
	start_with_smelter([], [], [], {"raw_ore_copper": 20})
	var grids := _build_grids()
	_open_smelter(grids)
	var ore_stack_id := ""
	for storage_entry in GameState.save_data.storage_grid:
		if storage_entry.item_id == "raw_ore_copper":
			ore_stack_id = storage_entry.instance_id

	_storage_board(grids).quick_move_requested.emit(ore_stack_id)

	assert_eq(SmelterFixture.count_in(GameState.save_data.holdings, INPUT, "raw_ore_copper"), 20)
	assert_eq(_manager(grids).get_toast().get_message(), "→ Schmelzofen")


# Rechtsklick auf jede Art von Item (kein Absturz, nur Ausrüstung wird fürs Verbessern gewählt)


func test_a_right_click_on_every_kind_of_item_never_breaks_the_upgrade_panel() -> void:
	start_with_smelter(
		[],
		[],
		[],
		{
			"raw_ore_copper": 5,
			"ingot_copper": 3,
			"glow_coal": 2,
			"bone_dust": 1,
			"spirit_essence": 1
		}
	)
	var grids := _build_grids()
	var board := _storage_board(grids)
	var upgrade_panel := grids.get_node("%UpgradePanel") as UpgradePanel

	for storage_entry in GameState.save_data.storage_grid:
		upgrade_panel.show_selection("")
		var storage_view := view_of(board, storage_entry.instance_id)
		storage_view.selected.emit(storage_entry.instance_id)

		var item := GameState.game_content.get_item(storage_entry.item_id)
		var is_gear := item is GridEquipmentItemDef
		assert_eq(
			(upgrade_panel.get_node("%NoSelectionLabel") as Label).visible,
			not is_gear,
			"Rechtsklick auf %s" % storage_entry.item_id
		)
