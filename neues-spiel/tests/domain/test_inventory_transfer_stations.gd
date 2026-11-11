extends GutTest

# Neu (PRD Inventar 4.3, 4.4, 5.1): Ein Item auf eine Station ziehen oder per Shift + Klick in ihr
# offenes Fenster schicken. Es kommt in das erste Fach, das Shift + Klick annimmt (Eingabe, Zusatz)
# und dessen Filter es durchlässt; die Ausgabe nimmt nichts von außen an.

const ORE := "raw_ore_copper"
const STATION := SmelterFixture.STATION_ID

var _content: GameContent


func before_all() -> void:
	_content = SmelterFixture.content()


func _stack_id(holdings: ItemHoldings, item_id: String) -> String:
	for storage_entry in holdings.storage_grid:
		if storage_entry.item_id == item_id:
			return storage_entry.instance_id
	return ""


func _insert(holdings: ItemHoldings, instance_id: String) -> Outcome:
	return InventoryTransfer.plan_insert_into_container(holdings, instance_id, STATION, _content)


func test_ore_dropped_on_the_smelter_goes_into_the_input() -> void:
	var holdings := SmelterFixture.holdings([], [], [], {ORE: 30})

	var outcome := _insert(holdings, _stack_id(holdings, ORE))

	assert_true(outcome.is_ok, outcome.code)
	var plan := outcome as TransferPlan
	assert_eq(plan.target_container_id, SmelterFixture.INPUT_ID)
	assert_eq(SmelterFixture.count_in(plan.holdings, SmelterFixture.INPUT_ID, ORE), 30)
	assert_eq(plan.holdings.count_of(ORE), 0)


func test_coal_dropped_on_the_smelter_goes_into_the_additive_compartment() -> void:
	var holdings := SmelterFixture.holdings([], [], [], {"glow_coal": 5})

	var plan := _insert(holdings, _stack_id(holdings, "glow_coal")) as TransferPlan

	assert_eq(plan.target_container_id, SmelterFixture.ADDITIVE_ID)


func test_ingots_are_not_taken_from_outside_into_the_output() -> void:
	var holdings := SmelterFixture.holdings([], [], [], {"ingot_copper": 5})

	var outcome := _insert(holdings, _stack_id(holdings, "ingot_copper"))

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)


func test_a_bag_or_another_station_is_refused() -> void:
	var holdings := SmelterFixture.holdings()
	var bag := GridItemEntry.create("bag-1", "bag_ore", 6, 0, 0)
	holdings = holdings.with_storage_grid([holdings.storage_grid[0], bag] as Array[GridItemEntry])

	assert_eq(_insert(holdings, "bag-1").code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)
	assert_eq(_insert(holdings, STATION).code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)


func test_a_full_input_reports_that_there_is_no_space() -> void:
	var full_input: Array = [[ORE, 50], [ORE, 50], [ORE, 50], [ORE, 50], [ORE, 50], [ORE, 50]]
	var holdings := SmelterFixture.holdings(full_input, [], [], {ORE: 10})

	var outcome := _insert(holdings, _stack_id(holdings, ORE))

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GRID_NO_SPACE)


func test_what_does_not_fit_stays_where_it_was() -> void:
	var nearly_full: Array = [[ORE, 50], [ORE, 50], [ORE, 50], [ORE, 50], [ORE, 50], [ORE, 40]]
	var holdings := SmelterFixture.holdings(nearly_full, [], [], {ORE: 30})

	var plan := _insert(holdings, _stack_id(holdings, ORE)) as TransferPlan

	assert_eq(plan.moved_count, 10)
	assert_eq(plan.leftover_count, 20)
	assert_eq(plan.holdings.count_of(ORE), 20)


func test_a_shift_click_sends_ore_into_the_open_smelter_window() -> void:
	var holdings := SmelterFixture.holdings([], [], [], {ORE: 30})
	var open_windows: Array[String] = [STATION]

	var outcome := InventoryTransfer.plan_quick_move(
		holdings, _stack_id(holdings, ORE), open_windows, _content
	)

	assert_true(outcome.is_ok, outcome.code)
	assert_eq((outcome as TransferPlan).target_container_id, SmelterFixture.INPUT_ID)


func test_a_shift_click_on_the_input_sends_the_ore_back_to_the_storage() -> void:
	var holdings := SmelterFixture.holdings([[ORE, 30]])

	var outcome := InventoryTransfer.plan_quick_move(holdings, "in-0", [], _content)

	assert_true(outcome.is_ok, outcome.code)
	assert_eq((outcome as TransferPlan).target_container_id, ContainerIds.STORAGE)
