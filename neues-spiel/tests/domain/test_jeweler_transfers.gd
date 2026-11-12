extends GutTest

# Neu (PRD Inventar 5.5): "Barren einfüllen" (`JewelerCraft.plan_fill_ingots`), "Fertiges → Lager"
# (`JewelerCraft.plan_empty_output`) und das Hineinziehen auf die Juwelier-Station. Fächer: Barren
# 2 x 2 (20 je Feld), Fertig 7 x 6 (nur Ausrüstung), kein Zusatzfach.

const INGOT := "ingot_copper"

var _content: GameContent


func before_all() -> void:
	_content = JewelerFixture.content()


func _fill(holdings: ItemHoldings) -> Outcome:
	return JewelerCraft.plan_fill_ingots(holdings, JewelerFixture.STATION_ID, _content)


func _empty(holdings: ItemHoldings) -> Outcome:
	return JewelerCraft.plan_empty_output(holdings, JewelerFixture.STATION_ID, _content)


func test_all_ingots_go_into_the_station_but_ore_stays() -> void:
	var holdings := JewelerFixture.holdings(
		[], [], {INGOT: 12, "ingot_iron": 5, "raw_ore_copper": 8}
	)

	var plan := _fill(holdings) as BulkTransferPlan

	assert_eq(plan.moved_count, 17)
	assert_eq(JewelerFixture.count_in(plan.holdings, JewelerFixture.INPUT_ID, INGOT), 12)
	assert_eq(plan.holdings.count_of("raw_ore_copper"), 8)


func test_what_does_not_fit_stays_in_the_storage() -> void:
	# 2 x 2 Felder zu je 20 Barren = 80.
	var plan := _fill(JewelerFixture.holdings([], [], {INGOT: 90})) as BulkTransferPlan

	assert_eq(plan.moved_count, 80)
	assert_eq(plan.holdings.count_of(INGOT), 10)


func test_without_ingots_there_is_nothing_to_fill_in() -> void:
	var outcome := _fill(JewelerFixture.holdings([], [], {"raw_ore_copper": 5}))

	assert_eq(outcome.code, ErrorCodes.JEWELER_NO_INGOTS)


func test_a_full_input_refuses_more_ingots() -> void:
	var full_input: Array = [[INGOT, 20], [INGOT, 20], [INGOT, 20], [INGOT, 20]]

	var outcome := _fill(JewelerFixture.holdings(full_input, [], {INGOT: 5}))

	assert_eq(outcome.code, ErrorCodes.JEWELER_INPUT_FULL)


func test_the_finished_pieces_go_into_the_storage_with_their_instance_ids() -> void:
	var holdings := JewelerFixture.holdings([], [["copper_ring", 1]])

	var outcome := _empty(holdings)

	assert_true(outcome.is_ok, outcome.code)
	var plan := outcome as BulkTransferPlan
	assert_eq(plan.moved_count, 1)
	assert_eq(plan.holdings.get_container_entries(JewelerFixture.OUTPUT_ID).size(), 0)
	assert_eq(plan.holdings.find_container_id("out-0"), ContainerIds.STORAGE)


func test_an_empty_output_has_nothing_to_empty() -> void:
	assert_eq(_empty(JewelerFixture.holdings()).code, ErrorCodes.JEWELER_OUTPUT_EMPTY)


func test_an_ingot_dropped_on_the_station_goes_into_the_ingot_compartment() -> void:
	var holdings := JewelerFixture.holdings([], [], {INGOT: 6})
	var ingot_stack_id := holdings.storage_grid[1].instance_id

	var outcome := InventoryTransfer.plan_insert_into_container(
		holdings, ingot_stack_id, JewelerFixture.STATION_ID, _content
	)

	assert_true(outcome.is_ok, outcome.code)
	assert_eq((outcome as TransferPlan).target_container_id, JewelerFixture.INPUT_ID)


func test_bone_dust_is_refused_by_the_station() -> void:
	var holdings := JewelerFixture.holdings([], [], {"bone_dust": 2})
	var dust_stack_id := holdings.storage_grid[1].instance_id

	var outcome := InventoryTransfer.plan_insert_into_container(
		holdings, dust_stack_id, JewelerFixture.STATION_ID, _content
	)

	assert_eq(outcome.code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)


func test_ingots_in_the_station_do_not_count_for_other_crafts() -> void:
	var holdings := JewelerFixture.holdings([[INGOT, 9]])

	assert_eq(holdings.count_of(INGOT), 0)
