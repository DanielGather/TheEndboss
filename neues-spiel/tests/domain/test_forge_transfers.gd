extends GutTest

# Neu (PRD Inventar 5.3): "Barren einfüllen" (`ForgeCraft.plan_fill_ingots`), "Fertiges → Lager"
# (`ForgeCraft.plan_empty_output`) und das Hineinziehen auf die Schmiede. Fächer: Barren 2 x 2
# (20 je Feld), Fertig 4 x 4 (nur Ausrüstung). Seit dem Item-Umbau stellt die Schmiede nichts mehr
# her; die Fächer und diese Schritte bleiben.

const INGOT := "ingot_copper"

var _content: GameContent


func before_all() -> void:
	_content = ForgeFixture.content()


func _fill(holdings: ItemHoldings) -> Outcome:
	return ForgeCraft.plan_fill_ingots(holdings, ForgeFixture.STATION_ID, _content)


func _empty(holdings: ItemHoldings) -> Outcome:
	return ForgeCraft.plan_empty_output(holdings, ForgeFixture.STATION_ID, _content)


func test_all_ingots_go_into_the_forge_but_ore_stays() -> void:
	var holdings := ForgeFixture.holdings([], [], {INGOT: 12, "ingot_iron": 5, "raw_ore_copper": 8})

	var plan := _fill(holdings) as BulkTransferPlan

	assert_eq(plan.moved_count, 17)
	assert_eq(ForgeFixture.count_in(plan.holdings, ForgeFixture.INPUT_ID, INGOT), 12)
	assert_eq(plan.holdings.count_of("raw_ore_copper"), 8)


func test_what_does_not_fit_stays_in_the_storage() -> void:
	# 2 x 2 Felder zu je 20 Barren = 80.
	var holdings := ForgeFixture.holdings([], [], {INGOT: 90})

	var plan := _fill(holdings) as BulkTransferPlan

	assert_eq(plan.moved_count, 80)
	assert_eq(plan.holdings.count_of(INGOT), 10)


func test_without_ingots_there_is_nothing_to_fill_in() -> void:
	var outcome := _fill(ForgeFixture.holdings([], [], {"raw_ore_copper": 5}))

	assert_eq(outcome.code, ErrorCodes.FORGE_NO_INGOTS)


func test_a_full_input_refuses_more_ingots() -> void:
	var full_input: Array = [[INGOT, 20], [INGOT, 20], [INGOT, 20], [INGOT, 20]]

	var outcome := _fill(ForgeFixture.holdings(full_input, [], {INGOT: 5}))

	assert_eq(outcome.code, ErrorCodes.FORGE_INPUT_FULL)


func test_the_finished_pieces_go_into_the_storage_with_their_instance_ids() -> void:
	var holdings := ForgeFixture.holdings([], [["gear_head", 1]])

	var outcome := _empty(holdings)

	assert_true(outcome.is_ok, outcome.code)
	var plan := outcome as BulkTransferPlan
	assert_eq(plan.moved_count, 1)
	assert_eq(plan.holdings.get_container_entries(ForgeFixture.OUTPUT_ID).size(), 0)
	assert_true(plan.holdings.find_container_id("out-0") == ContainerIds.STORAGE)


func test_an_empty_output_has_nothing_to_empty() -> void:
	assert_eq(_empty(ForgeFixture.holdings()).code, ErrorCodes.FORGE_OUTPUT_EMPTY)


func test_an_ingot_dropped_on_the_forge_goes_into_the_ingot_compartment() -> void:
	var holdings := ForgeFixture.holdings([], [], {INGOT: 6})
	var ingot_stack_id := holdings.storage_grid[1].instance_id

	var outcome := InventoryTransfer.plan_insert_into_container(
		holdings, ingot_stack_id, ForgeFixture.STATION_ID, _content
	)

	assert_true(outcome.is_ok, outcome.code)
	assert_eq((outcome as TransferPlan).target_container_id, ForgeFixture.INPUT_ID)


func test_bone_dust_dropped_on_the_forge_is_refused_because_there_is_no_additive_compartment(
) -> void:
	# PRD Essenzen 4: Der Zusatz kommt aus Taschen und Lager, die Schmiede hat kein Zusatzfach mehr.
	var holdings := ForgeFixture.holdings([], [], {"bone_dust": 2})
	var dust_stack_id := holdings.storage_grid[1].instance_id

	var outcome := InventoryTransfer.plan_insert_into_container(
		holdings, dust_stack_id, ForgeFixture.STATION_ID, _content
	)

	assert_eq(outcome.code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)


func test_ore_is_refused_by_the_forge() -> void:
	var holdings := ForgeFixture.holdings([], [], {"raw_ore_copper": 2})
	var ore_stack_id := holdings.storage_grid[1].instance_id

	var outcome := InventoryTransfer.plan_insert_into_container(
		holdings, ore_stack_id, ForgeFixture.STATION_ID, _content
	)

	assert_eq(outcome.code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)


func test_ingots_in_the_forge_do_not_count_for_other_crafts() -> void:
	var holdings := ForgeFixture.holdings([[INGOT, 9]])

	assert_eq(holdings.count_of(INGOT), 0)
