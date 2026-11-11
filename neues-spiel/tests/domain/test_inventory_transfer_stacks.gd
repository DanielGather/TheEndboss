extends GutTest

# Neu (PRD Inventar 4.3, 4.4): Stapel zusammenlegen (`plan_merge_stacks`) und Shift + Klick
# (`plan_quick_move`). Das Hineinlegen in eine Tasche steht in test_inventory_transfer.gd; die Werte
# von Hand sind dort beschrieben (Erzbeutel, Rucksack, Schatulle; Stapelgrößen Erz 50, Barren 20).

const ORE_BAG: String = "ore-bag"
const BACKPACK: String = "backpack"
const JEWEL_BOX: String = "jewel-box"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


## Lager mit den drei Taschen (Spalten 0, 3, 6 in Zeile 0), dem Hut "hat" bei 0,2, dem Ring "ring"
## bei 4,2, dem Stapel "ore-a" (30 Erz) bei 0,5 und dem Stapel "ore-b" (40 Erz) bei 1,5; im
## aktiven Raster der Helm "worn" bei 0,0.
func _holdings() -> ItemHoldings:
	var active: Array[GridItemEntry] = [GridItemEntry.create("worn", "iron_hat", 0, 0, 0)]
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create(ORE_BAG, "bag_ore", 0, 0, 0),
		GridItemEntry.create(BACKPACK, "bag_leather_backpack", 3, 0, 0),
		GridItemEntry.create(JEWEL_BOX, "bag_jewelry_box", 6, 0, 0),
		GridItemEntry.create("hat", "iron_hat", 0, 2, 0),
		GridItemEntry.create("ring", "copper_ring", 4, 2, 0),
		GridItemEntry.create("ore-a", "raw_ore_copper", 0, 5, 0, false, 30),
		GridItemEntry.create("ore-b", "raw_ore_copper", 1, 5, 0, false, 40),
	]
	return ItemHoldings.create(active, storage, {}, 10)


func _transfer(holdings: ItemHoldings, instance_id: String, target_id: String) -> Outcome:
	return InventoryTransfer.plan_insert_into_container(holdings, instance_id, target_id, _content)


func _quick(holdings: ItemHoldings, instance_id: String, open: Array[String]) -> Outcome:
	return InventoryTransfer.plan_quick_move(holdings, instance_id, open, _content)


## Die 20 Felder des Erzbeutels: 19 Stapel à 50 Erz und als letzter ("part") einer mit `last_count`.
func _packed_ore_bag(last_count: int) -> Array[GridItemEntry]:
	var packed: Array[GridItemEntry] = []
	for index in 19:
		packed.append(
			GridItemEntry.create(
				"full-%d" % index, "raw_ore_copper", index % 5, int(index / 5.0), 0, false, 50
			)
		)
	packed.append(GridItemEntry.create("part", "raw_ore_copper", 4, 3, 0, false, last_count))
	return packed


func _no_windows() -> Array[String]:
	return [] as Array[String]


# Zusammenlegen


func test_two_stacks_of_the_same_material_merge_up_to_the_stack_size() -> void:
	var outcome := InventoryTransfer.plan_merge_stacks(_holdings(), "ore-a", "ore-b", _content)

	assert_true(outcome.is_ok, outcome.code)
	var plan := outcome as TransferPlan
	assert_eq(plan.moved_count, 10, "40 + 10 = 50")
	assert_eq(plan.leftover_count, 20)
	assert_eq(plan.holdings.find_entry("ore-b").count, 50)
	assert_eq(plan.holdings.find_entry("ore-a").count, 20)


func test_merging_the_bigger_stack_onto_the_smaller_one_moves_what_fits() -> void:
	var plan := InventoryTransfer.plan_merge_stacks(_holdings(), "ore-b", "ore-a", _content)

	assert_eq((plan as TransferPlan).holdings.find_entry("ore-a").count, 50, "30 + 20")
	assert_eq((plan as TransferPlan).holdings.find_entry("ore-b").count, 20)


func test_a_stack_that_fits_completely_disappears_after_merging() -> void:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("small", "raw_ore_copper", 0, 0, 0, false, 10),
		GridItemEntry.create("ore-a", "raw_ore_copper", 1, 0, 0, false, 30),
	]

	var outcome := InventoryTransfer.plan_merge_stacks(
		ItemHoldings.create([], storage), "ore-a", "small", _content
	)

	var plan := outcome as TransferPlan
	assert_eq(plan.moved_count, 30)
	assert_eq(plan.leftover_count, 0)
	assert_eq(plan.holdings.find_entry("small").count, 40)
	assert_null(plan.holdings.find_entry("ore-a"))


func test_a_full_target_stack_does_not_take_more() -> void:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("full", "raw_ore_copper", 0, 0, 0, false, 50),
		GridItemEntry.create("ore-a", "raw_ore_copper", 1, 0, 0, false, 30),
	]

	var outcome := InventoryTransfer.plan_merge_stacks(
		ItemHoldings.create([], storage), "ore-a", "full", _content
	)

	assert_eq(outcome.code, ErrorCodes.STACK_MERGE_INVALID)


func test_stacks_in_different_containers_merge_as_well() -> void:
	var holdings := (_transfer(_holdings(), "ore-a", ORE_BAG) as TransferPlan).holdings
	var bag_stack_id := holdings.get_bag_entries(ORE_BAG)[0].instance_id

	var outcome := InventoryTransfer.plan_merge_stacks(holdings, "ore-b", bag_stack_id, _content)

	assert_true(outcome.is_ok, outcome.code)
	var plan := outcome as TransferPlan
	assert_eq(plan.target_container_id, ORE_BAG)
	assert_eq(plan.holdings.get_bag_entries(ORE_BAG)[0].count, 50)


func test_stacks_of_different_items_or_gear_do_not_merge() -> void:
	var holdings := _holdings()

	assert_eq(
		InventoryTransfer.plan_merge_stacks(holdings, "ore-a", "hat", _content).code,
		ErrorCodes.STACK_MERGE_INVALID
	)
	assert_eq(
		InventoryTransfer.plan_merge_stacks(holdings, "hat", "worn", _content).code,
		ErrorCodes.STACK_MERGE_INVALID,
		"zwei Helme sind keine Stapel"
	)
	assert_eq(
		InventoryTransfer.plan_merge_stacks(holdings, "ore-a", "ore-a", _content).code,
		ErrorCodes.STACK_MERGE_INVALID
	)
	assert_eq(
		InventoryTransfer.plan_merge_stacks(holdings, "ore-a", "nope", _content).code,
		ErrorCodes.GRID_ITEM_NOT_FOUND
	)


# Shift + Klick


func test_shift_click_sends_a_storage_item_into_the_first_open_window_that_takes_it() -> void:
	var open: Array[String] = [JEWEL_BOX, BACKPACK]

	var plan := _quick(_holdings(), "hat", open) as TransferPlan

	assert_eq(plan.target_container_id, BACKPACK, "die Schatulle nimmt keinen Helm")


func test_shift_click_prefers_the_topmost_window() -> void:
	var open: Array[String] = [BACKPACK, JEWEL_BOX]

	var plan := _quick(_holdings(), "ring", open) as TransferPlan

	assert_eq(plan.target_container_id, BACKPACK)


func test_shift_click_sends_gear_into_the_active_grid_when_no_window_takes_it() -> void:
	var open: Array[String] = [ORE_BAG]

	var plan := _quick(_holdings(), "hat", open) as TransferPlan

	assert_eq(plan.target_container_id, ContainerIds.ACTIVE)
	assert_eq(GridFixture.describe(plan.holdings.active_grid).size(), 2)


func test_shift_click_on_material_without_a_window_has_no_place() -> void:
	var outcome := _quick(_holdings(), "ore-a", _no_windows())

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.QUICK_MOVE_NO_PLACE)


func test_shift_click_on_a_bag_has_no_place_in_a_bag_that_does_not_name_it() -> void:
	var open: Array[String] = [ORE_BAG]

	var outcome := _quick(_holdings(), JEWEL_BOX, open)

	assert_eq(outcome.code, ErrorCodes.QUICK_MOVE_NO_PLACE)


func test_shift_click_on_a_bag_goes_into_the_open_backpack() -> void:
	var open: Array[String] = [BACKPACK]

	var outcome := _quick(_holdings(), JEWEL_BOX, open)

	assert_true(outcome.is_ok, outcome.code)
	assert_eq((outcome as TransferPlan).target_container_id, BACKPACK)


func test_shift_click_on_an_item_in_a_bag_sends_it_to_the_storage() -> void:
	var holdings := (_transfer(_holdings(), "hat", BACKPACK) as TransferPlan).holdings

	var plan := _quick(holdings, "hat", _no_windows()) as TransferPlan

	assert_eq(plan.target_container_id, ContainerIds.STORAGE)
	assert_eq(plan.holdings.get_bag_entries(BACKPACK).size(), 0)
	assert_eq(plan.holdings.find_container_id("hat"), ContainerIds.STORAGE)


func test_shift_click_on_an_item_in_the_active_grid_sends_it_to_the_storage() -> void:
	var plan := _quick(_holdings(), "worn", _no_windows()) as TransferPlan

	assert_eq(plan.target_container_id, ContainerIds.STORAGE)
	assert_eq(plan.holdings.active_grid.size(), 0)


func test_shift_click_into_a_full_storage_fails_with_no_space() -> void:
	var content := SaveFixture.load_content()
	content.inventory_grid_config.storage_grid_size = Vector2i(1, 1)
	var storage: Array[GridItemEntry] = [GridItemEntry.create("filler", "copper_ring", 0, 0, 0)]
	var active: Array[GridItemEntry] = [GridItemEntry.create("worn", "copper_ring", 0, 0, 0)]
	var holdings := ItemHoldings.create(active, storage)

	var outcome := InventoryTransfer.plan_quick_move(holdings, "worn", _no_windows(), content)

	assert_eq(outcome.code, ErrorCodes.GRID_NO_SPACE)


func test_shift_click_on_an_unknown_item_is_refused() -> void:
	assert_eq(_quick(_holdings(), "nope", _no_windows()).code, ErrorCodes.GRID_ITEM_NOT_FOUND)
