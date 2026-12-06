extends GutTest

# Neu (PRD Inventar 4.5, 6): Material als Stapel in `ItemHoldings` ablegen (`with_material_added`:
# erst passende Taschen, engster Filter zuerst, dann das Lager) und verbrauchen (`with_taken`: erst
# die Taschen, dann das Lager, kleinste Stapel zuerst). Die Regeln des Zählens, Suchens und
# Entfernens stehen in test_item_holdings.gd. Erwartete Werte von Hand: Erzbeutel innen 20 Felder
# (nur Material), Lederrucksack innen 25 Felder, Schmuckschatulle innen 9 Felder (nur Schmuck);
# Stapel: Kupfererz 50, Kupferbarren 20.

const ORE_BAG: String = "ore-bag"
const BACKPACK: String = "backpack"
const JEWEL_BOX: String = "jewel-box"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


## Ein Bestand mit diesen Taschen im Lager (Spalten 0, 2, 4 in Zeile 0, in der Reihenfolge der IDs).
func _holdings_with_bags(bag_ids: Array[String]) -> ItemHoldings:
	var storage: Array[GridItemEntry] = []
	var column := 0
	for bag_id in bag_ids:
		var item_id := "bag_ore"
		if bag_id == BACKPACK:
			item_id = "bag_leather_backpack"
		elif bag_id == JEWEL_BOX:
			item_id = "bag_jewelry_box"
		storage.append(GridItemEntry.create(bag_id, item_id, column, 0, 0))
		column += 3
	return ItemHoldings.create([], storage)


func _all_bags() -> ItemHoldings:
	return _holdings_with_bags([ORE_BAG, BACKPACK, JEWEL_BOX] as Array[String])


func _counts(entries: Array[GridItemEntry]) -> Array[int]:
	var counts: Array[int] = []
	for container_entry in entries:
		counts.append(container_entry.count)
	return counts


func _content_with_storage(storage_size: Vector2i) -> GameContent:
	var content := SaveFixture.load_content()
	content.inventory_grid_config.storage_grid_size = storage_size
	return content


# Material ablegen


func test_material_goes_into_the_ore_bag_before_the_storage() -> void:
	var insertion := _all_bags().with_material_added("raw_ore_copper", 30, _content)

	assert_eq(insertion.leftover_count, 0)
	assert_eq(_counts(insertion.holdings.get_bag_entries(ORE_BAG)), [30] as Array[int])
	assert_eq(insertion.holdings.get_bag_entries(BACKPACK).size(), 0, "der Rucksack bleibt leer")
	assert_eq(insertion.holdings.storage_grid.size(), 3, "im Lager liegen nur die drei Taschen")


func test_the_narrowest_filter_comes_first_even_when_the_wide_bag_lies_earlier() -> void:
	# Der Rucksack liegt vor dem Erzbeutel im Lager, nimmt aber mehr Arten an.
	var holdings := _holdings_with_bags([BACKPACK, ORE_BAG] as Array[String])

	var insertion := holdings.with_material_added("raw_ore_copper", 10, _content)

	assert_eq(_counts(insertion.holdings.get_bag_entries(ORE_BAG)), [10] as Array[int])
	assert_eq(insertion.holdings.get_bag_entries(BACKPACK).size(), 0)


func test_two_bags_with_the_same_filter_are_filled_in_the_order_of_the_storage() -> void:
	var holdings := _holdings_with_bags(["bag-a", "bag-b"] as Array[String])

	var insertion := holdings.with_material_added("raw_ore_copper", 10, _content)

	assert_eq(_counts(insertion.holdings.get_bag_entries("bag-a")), [10] as Array[int])
	assert_eq(insertion.holdings.get_bag_entries("bag-b").size(), 0)


func test_material_is_stacked_onto_an_existing_stack_before_a_new_one_starts() -> void:
	var first := _all_bags().with_material_added("raw_ore_copper", 30, _content).holdings

	var second := first.with_material_added("raw_ore_copper", 30, _content)

	assert_eq(_counts(second.holdings.get_bag_entries(ORE_BAG)), [50, 10] as Array[int])


func test_a_full_ore_bag_spills_into_the_backpack_and_then_into_the_storage() -> void:
	# Ein Erzbeutel fasst 20 Felder à 20 Barren = 400, der Rucksack 25 Felder = 500.
	var insertion := _all_bags().with_material_added("ingot_copper", 1000, _content)

	assert_eq(insertion.leftover_count, 0)
	assert_eq(insertion.holdings.get_bag_entries(ORE_BAG).size(), 20)
	assert_eq(insertion.holdings.get_bag_entries(BACKPACK).size(), 25)
	var storage_ingots := 0
	for storage_entry in insertion.holdings.storage_grid:
		if storage_entry.item_id == "ingot_copper":
			storage_ingots += storage_entry.count
	assert_eq(storage_ingots, 100, "1000 - 400 - 500")
	assert_eq(insertion.holdings.count_of("ingot_copper"), 1000)


func test_without_a_bag_material_lies_in_the_storage_as_stacks() -> void:
	var insertion := ItemHoldings.create_empty().with_material_added(
		"raw_ore_copper", 120, _content
	)

	assert_eq(insertion.leftover_count, 0)
	assert_eq(_counts(insertion.holdings.storage_grid), [50, 50, 20] as Array[int])
	assert_eq(
		GridFixture.describe(insertion.holdings.storage_grid).slice(0, 2),
		["stack-0:raw_ore_copper@0,0/0", "stack-1:raw_ore_copper@1,0/0"]
	)


func test_what_fits_nowhere_is_left_over() -> void:
	var content := _content_with_storage(Vector2i(1, 1))

	var insertion := ItemHoldings.create_empty().with_material_added("raw_ore_copper", 60, content)

	assert_eq(insertion.holdings.count_of("raw_ore_copper"), 50, "ein Feld, ein Stapel")
	assert_eq(insertion.leftover_count, 10)


func test_a_jewelry_box_does_not_take_material() -> void:
	var holdings := _holdings_with_bags([JEWEL_BOX] as Array[String])

	var insertion := holdings.with_material_added("raw_ore_copper", 5, _content)

	assert_eq(insertion.holdings.get_bag_entries(JEWEL_BOX).size(), 0)
	assert_eq(insertion.holdings.storage_grid.size(), 2, "die Schatulle und ein Stapel Erz")


func test_gear_is_not_material_and_stays_left_over() -> void:
	var insertion := ItemHoldings.create_empty().with_material_added("gear_head", 1, _content)

	assert_eq(insertion.leftover_count, 1)
	assert_eq(insertion.holdings.get_all_entries().size(), 0)


func test_an_unknown_item_stays_left_over() -> void:
	var insertion := ItemHoldings.create_empty().with_material_added("nope", 3, _content)

	assert_eq(insertion.leftover_count, 3)


func test_zero_or_a_negative_quantity_changes_nothing() -> void:
	var holdings := _all_bags()

	for quantity: int in [0, -4]:
		var insertion := holdings.with_material_added("raw_ore_copper", quantity, _content)

		assert_eq(insertion.leftover_count, 0)
		assert_same(insertion.holdings, holdings)


func test_every_new_stack_gets_its_own_id_and_the_counter_moves_on() -> void:
	var first := _all_bags().with_material_added("raw_ore_copper", 120, _content)
	var second := first.holdings.with_material_added("ingot_copper", 30, _content)

	var seen_ids: Dictionary[String, bool] = {}
	for container_entry in second.holdings.get_all_entries():
		assert_false(seen_ids.has(container_entry.instance_id), container_entry.instance_id)
		seen_ids[container_entry.instance_id] = true
	assert_gt(second.holdings.next_stack_number, first.holdings.next_stack_number)
	for container_entry in second.holdings.get_bag_entries(ORE_BAG):
		assert_true(container_entry.instance_id.begins_with("stack-"))


func test_adding_material_does_not_change_the_holdings_it_was_given() -> void:
	var holdings := _all_bags()

	holdings.with_material_added("raw_ore_copper", 120, _content)

	assert_eq(holdings.get_bag_entries(ORE_BAG).size(), 0)
	assert_eq(holdings.next_stack_number, 0)


# Material verbrauchen


func test_taking_material_empties_the_bags_before_the_storage() -> void:
	# 30 Erz als Stapel im Lager, 20 Erz im Erzbeutel.
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create(ORE_BAG, "bag_ore", 0, 0, 0),
		GridItemEntry.create("loose", "raw_ore_copper", 3, 0, 0, false, 30),
	]
	var bag_entries: Array[GridItemEntry] = [
		GridItemEntry.create("in-bag", "raw_ore_copper", 0, 0, 0, false, 20)
	]
	var contents: Dictionary[String, BagContents] = {
		ORE_BAG: BagContents.create(ORE_BAG, bag_entries)
	}
	var holdings := ItemHoldings.create([], storage, contents)

	var taken := holdings.with_taken("raw_ore_copper", 25, _content)

	assert_eq(taken.count_of("raw_ore_copper"), 25)
	assert_eq(taken.get_bag_entries(ORE_BAG).size(), 0, "der Erzbeutel ist zuerst leer")
	assert_eq(taken.storage_grid[1].count, 25, "5 Stück kamen aus dem Lager")


func test_taking_more_than_there_is_takes_everything() -> void:
	var holdings := _all_bags().with_material_added("raw_ore_copper", 10, _content).holdings

	var taken := holdings.with_taken("raw_ore_copper", 99, _content)

	assert_eq(taken.count_of("raw_ore_copper"), 0)


func test_taking_removes_emptied_stacks_and_keeps_other_items() -> void:
	var holdings := _all_bags().with_material_added("raw_ore_copper", 50, _content).holdings
	holdings = holdings.with_material_added("ingot_copper", 5, _content).holdings

	var taken := holdings.with_taken("raw_ore_copper", 50, _content)

	assert_eq(taken.count_of("raw_ore_copper"), 0)
	assert_eq(taken.count_of("ingot_copper"), 5)
	assert_eq(taken.get_bag_entries(ORE_BAG).size(), 1, "nur der Stapel Barren bleibt")


func test_taking_starts_with_the_smallest_stack() -> void:
	var holdings := _all_bags().with_material_added("raw_ore_copper", 60, _content).holdings
	assert_eq(_counts(holdings.get_bag_entries(ORE_BAG)), [50, 10] as Array[int])

	var taken := holdings.with_taken("raw_ore_copper", 15, _content)

	assert_eq(_counts(taken.get_bag_entries(ORE_BAG)), [45] as Array[int])


func test_taking_does_not_change_the_holdings_it_was_given() -> void:
	var holdings := _all_bags().with_material_added("raw_ore_copper", 10, _content).holdings

	holdings.with_taken("raw_ore_copper", 10, _content)

	assert_eq(holdings.count_of("raw_ore_copper"), 10)


func test_with_inputs_taken_takes_every_input() -> void:
	var holdings := _all_bags().with_material_added("raw_ore_copper", 30, _content).holdings
	holdings = holdings.with_material_added("ingot_copper", 8, _content).holdings
	var inputs: Array[RecipeInput] = [
		RecipeInput.create("raw_ore_copper", 12), RecipeInput.create("ingot_copper", 3)
	]

	var taken := holdings.with_inputs_taken(inputs, _content)

	assert_eq(taken.count_of("raw_ore_copper"), 18)
	assert_eq(taken.count_of("ingot_copper"), 5)
