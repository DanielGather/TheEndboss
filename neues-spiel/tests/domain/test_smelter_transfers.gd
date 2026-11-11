extends GutTest

# Neu (PRD Inventar 5.2): "Alles Erz einfüllen" (`SmelterCraft.plan_fill_ore`) und "Ausgabe → Lager"
# (`SmelterCraft.plan_empty_output`). Der Ofen "smelter-1" liegt oben links im Lager (4 x 3), die
# Eingabe fasst 3 x 2 Felder (Erz, 50 je Feld), die Ausgabe 3 x 2 Felder (Barren, 20 je Feld).

const ORE := "raw_ore_copper"
const INGOT := "ingot_copper"

var _content: GameContent


func before_all() -> void:
	_content = SmelterFixture.content()


func _fill(holdings: ItemHoldings) -> Outcome:
	return SmelterCraft.plan_fill_ore(holdings, SmelterFixture.STATION_ID, _content)


func _empty(holdings: ItemHoldings) -> Outcome:
	return SmelterCraft.plan_empty_output(holdings, SmelterFixture.STATION_ID, _content)


# Alles Erz einfüllen


func test_all_ore_of_the_storage_goes_into_the_input() -> void:
	var holdings := SmelterFixture.holdings([], [], [], {ORE: 30, "raw_ore_iron": 12, INGOT: 3})

	var outcome := _fill(holdings)

	assert_true(outcome.is_ok, outcome.code)
	var plan := outcome as BulkTransferPlan
	assert_eq(plan.moved_count, 42)
	assert_eq(SmelterFixture.count_in(plan.holdings, SmelterFixture.INPUT_ID, ORE), 30)
	assert_eq(SmelterFixture.count_in(plan.holdings, SmelterFixture.INPUT_ID, "raw_ore_iron"), 12)
	assert_eq(plan.holdings.count_of(ORE), 0, "im Lager liegt keines mehr")
	assert_eq(plan.holdings.count_of(INGOT), 3, "Barren bleiben im Lager")


func test_the_ore_of_the_bags_goes_into_the_input_too() -> void:
	var bag := GridItemEntry.create("bag-1", "bag_ore", 4, 0, 0)
	var base := SmelterFixture.holdings()
	base = base.with_storage_grid([base.storage_grid[0], bag] as Array[GridItemEntry])
	var holdings := SaveFixture.holdings_with({ORE: 25}, _content, base)
	assert_eq(holdings.get_bag_entries("bag-1")[0].count, 25, "das Erz liegt im Erzbeutel")

	var outcome := _fill(holdings)

	var plan := outcome as BulkTransferPlan
	assert_eq(plan.moved_count, 25)
	assert_eq(plan.holdings.get_bag_entries("bag-1").size(), 0)


func test_the_ore_already_in_the_input_is_topped_up_not_duplicated() -> void:
	var holdings := SmelterFixture.holdings([[ORE, 20]], [], [], {ORE: 10})

	var plan := _fill(holdings) as BulkTransferPlan

	assert_eq(plan.holdings.get_container_entries(SmelterFixture.INPUT_ID).size(), 1)
	assert_eq(SmelterFixture.count_in(plan.holdings, SmelterFixture.INPUT_ID, ORE), 30)


func test_what_does_not_fit_stays_in_the_storage() -> void:
	# Sechs Felder je 50 = 300 Erz passen in die Eingabe.
	var holdings := SmelterFixture.holdings([], [], [], {ORE: 320})

	var plan := _fill(holdings) as BulkTransferPlan

	assert_eq(plan.moved_count, 300)
	assert_eq(plan.holdings.count_of(ORE), 20)


func test_without_ore_there_is_nothing_to_fill_in() -> void:
	var outcome := _fill(SmelterFixture.holdings([], [], [], {INGOT: 5}))

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMELTER_NO_ORE)


func test_a_full_input_refuses_more_ore() -> void:
	var full_input: Array = [[ORE, 50], [ORE, 50], [ORE, 50], [ORE, 50], [ORE, 50], [ORE, 50]]

	var outcome := _fill(SmelterFixture.holdings(full_input, [], [], {ORE: 10}))

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMELTER_INPUT_FULL)


func test_filling_an_unknown_station_fails() -> void:
	var outcome := SmelterCraft.plan_fill_ore(SmelterFixture.holdings(), "nope", _content)

	assert_eq(outcome.code, ErrorCodes.SMELTER_UNKNOWN_STATION)


# Ausgabe → Lager


func test_the_output_goes_into_the_storage() -> void:
	var holdings := SmelterFixture.holdings([], [], [[INGOT, 7], ["ingot_iron", 3]])

	var outcome := _empty(holdings)

	assert_true(outcome.is_ok, outcome.code)
	var plan := outcome as BulkTransferPlan
	assert_eq(plan.moved_count, 10)
	assert_eq(plan.holdings.get_container_entries(SmelterFixture.OUTPUT_ID).size(), 0)
	assert_eq(plan.holdings.count_of(INGOT), 7)
	assert_eq(plan.holdings.count_of("ingot_iron"), 3)


func test_the_output_goes_into_a_bag_that_takes_it_before_the_storage() -> void:
	var bag := GridItemEntry.create("bag-1", "bag_ore", 4, 0, 0)
	var base := SmelterFixture.holdings([], [], [[INGOT, 7]])
	base = base.with_storage_grid([base.storage_grid[0], bag] as Array[GridItemEntry])

	var plan := _empty(base) as BulkTransferPlan

	assert_eq(plan.holdings.get_bag_entries("bag-1")[0].count, 7)


func test_ingots_join_a_stack_in_the_storage() -> void:
	var holdings := SmelterFixture.holdings([], [], [[INGOT, 4]], {INGOT: 10})

	var plan := _empty(holdings) as BulkTransferPlan

	var ingot_stacks := 0
	for storage_entry in plan.holdings.storage_grid:
		if storage_entry.item_id == INGOT:
			ingot_stacks += 1
			assert_eq(storage_entry.count, 14)
	assert_eq(ingot_stacks, 1)


func test_an_empty_output_has_nothing_to_empty() -> void:
	var outcome := _empty(SmelterFixture.holdings())

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMELTER_OUTPUT_EMPTY)


func test_what_finds_no_place_stays_in_the_output() -> void:
	var tiny_content := SmelterFixture.content().duplicate() as GameContent
	tiny_content.inventory_grid_config = (
		tiny_content.inventory_grid_config.duplicate() as InventoryGridConfig
	)
	tiny_content.inventory_grid_config.storage_grid_size = Vector2i(4, 3)
	var holdings := SmelterFixture.holdings([], [], [[INGOT, 7]])

	var outcome := SmelterCraft.plan_empty_output(holdings, SmelterFixture.STATION_ID, tiny_content)

	assert_false(outcome.is_ok, "der Ofen füllt das Lager, kein Platz für die Barren")
	assert_eq(outcome.code, ErrorCodes.GRID_NO_SPACE)


func test_emptying_an_unknown_station_fails() -> void:
	var outcome := SmelterCraft.plan_empty_output(SmelterFixture.holdings(), "nope", _content)

	assert_eq(outcome.code, ErrorCodes.SMELTER_UNKNOWN_STATION)
