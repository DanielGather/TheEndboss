extends GutTest

# Neu (PRD Inventar 4.3, 4.4, Akzeptanzkriterien 9 bis 12): `InventoryTransfer` entscheidet, ob ein
# Item in eine Tasche gelegt, ein Stapel zusammengelegt oder per Shift + Klick verschoben werden
# darf. Erwartete Werte von Hand mit den echten Taschen (`game_content.tres`):
#   Erzbeutel 2 x 2 (innen 5 x 4, nur Material), Lederrucksack 3 x 3 (innen 5 x 5, Material,
#   Ausrüstung, Schmuck, Rahmen), Schmuckschatulle 2 x 1 (innen 3 x 3, nur Schmuck);
#   Stapelgrößen: Kupfererz 50, Kupferbarren 20.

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
	var active: Array[GridItemEntry] = [GridItemEntry.create("worn", "gear_head", 0, 0, 0)]
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create(ORE_BAG, "bag_ore", 0, 0, 0),
		GridItemEntry.create(BACKPACK, "bag_leather_backpack", 3, 0, 0),
		GridItemEntry.create(JEWEL_BOX, "bag_jewelry_box", 6, 0, 0),
		GridItemEntry.create("hat", "gear_head", 0, 2, 0),
		GridItemEntry.create("ring", "gear_ring", 4, 2, 0),
		GridItemEntry.create("ore-a", "raw_ore_copper", 0, 5, 0, false, 30),
		GridItemEntry.create("ore-b", "raw_ore_copper", 1, 5, 0, false, 40),
	]
	return ItemHoldings.create(active, storage, {}, 10)


func _transfer(holdings: ItemHoldings, instance_id: String, target_id: String) -> Outcome:
	return InventoryTransfer.plan_insert_into_container(holdings, instance_id, target_id, _content)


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


# In eine Tasche legen


func test_a_gear_item_goes_into_the_backpack_and_keeps_its_instance_id() -> void:
	var outcome := _transfer(_holdings(), "hat", BACKPACK)

	assert_true(outcome.is_ok, outcome.code)
	var plan := outcome as TransferPlan
	assert_eq(plan.target_container_id, BACKPACK)
	assert_eq(plan.moved_count, 1)
	assert_eq(plan.leftover_count, 0)
	assert_eq(
		GridFixture.describe(plan.holdings.get_bag_entries(BACKPACK)), ["hat:gear_head@0,0/0"]
	)
	assert_eq(plan.holdings.find_container_id("hat"), BACKPACK, "der Hut liegt nicht mehr im Lager")


func test_the_ore_bag_does_not_take_gear() -> void:
	var outcome := _transfer(_holdings(), "hat", ORE_BAG)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)


func test_the_jewelry_box_takes_jewelry_but_not_gear_or_material() -> void:
	assert_true(_transfer(_holdings(), "ring", JEWEL_BOX).is_ok)
	assert_eq(_transfer(_holdings(), "hat", JEWEL_BOX).code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)
	assert_eq(
		_transfer(_holdings(), "ore-a", JEWEL_BOX).code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM
	)


func test_the_backpack_takes_the_ore_bag_and_the_jewelry_box() -> void:
	for bag_id: String in [ORE_BAG, JEWEL_BOX]:
		var outcome := _transfer(_holdings(), bag_id, BACKPACK)

		assert_true(outcome.is_ok, "%s in den Rucksack: %s" % [bag_id, outcome.code])
		assert_eq((outcome as TransferPlan).holdings.find_container_id(bag_id), BACKPACK)


func test_the_ore_bag_and_the_jewelry_box_take_no_bags() -> void:
	for target_id: String in [ORE_BAG, JEWEL_BOX]:
		for bag_id: String in [BACKPACK, ORE_BAG, JEWEL_BOX]:
			if bag_id == target_id:
				continue
			var outcome := _transfer(_holdings(), bag_id, target_id)

			assert_eq(
				outcome.code,
				ErrorCodes.GRID_CONTAINER_REJECTS_ITEM,
				"%s in %s" % [bag_id, target_id]
			)


func test_a_bag_in_the_backpack_keeps_its_contents_and_still_counts_and_is_found() -> void:
	var holdings := _holdings().with_bag_entries(
		ORE_BAG, [GridItemEntry.create("ore-in-bag", "raw_ore_copper", 0, 0, 0, false, 30)]
	)

	var moved := (_transfer(holdings, ORE_BAG, BACKPACK) as TransferPlan).holdings

	assert_eq(moved.get_bag_entries(ORE_BAG).size(), 1, "der Inhalt wandert mit")
	assert_eq(moved.count_of("raw_ore_copper"), 100, "70 lose im Lager und 30 im Beutel")
	assert_eq(moved.get_container_def(ORE_BAG, _content).size, Vector2i(5, 4))
	assert_eq(moved.with_taken("raw_ore_copper", 10, _content).count_of("raw_ore_copper"), 90)


func test_new_ore_goes_into_the_ore_bag_even_inside_the_backpack() -> void:
	var moved := (_transfer(_holdings(), ORE_BAG, BACKPACK) as TransferPlan).holdings

	var insertion := moved.with_material_added("raw_ore_copper", 12, _content)

	assert_eq(insertion.leftover_count, 0)
	assert_eq(insertion.holdings.get_bag_entries(ORE_BAG)[0].count, 12)


func test_taking_a_bag_out_of_the_game_takes_what_is_inside_it() -> void:
	var holdings := _holdings().with_bag_entries(
		ORE_BAG, [GridItemEntry.create("ore-in-bag", "raw_ore_copper", 0, 0, 0, false, 5)]
	)
	var nested := (_transfer(holdings, ORE_BAG, BACKPACK) as TransferPlan).holdings

	var without_backpack := nested.without_instance(BACKPACK)

	assert_false(without_backpack.has_instance("ore-in-bag"))
	assert_false(without_backpack.bag_contents.has(ORE_BAG))


func test_a_bag_cannot_go_into_itself() -> void:
	var outcome := _transfer(_holdings(), BACKPACK, BACKPACK)

	assert_false(outcome.is_ok)


func test_an_item_that_already_lies_there_is_not_moved() -> void:
	var outcome := _transfer(_holdings(), "ring", ContainerIds.STORAGE)

	assert_eq(outcome.code, ErrorCodes.TRANSFER_SAME_CONTAINER)


func test_an_unknown_bag_or_item_is_refused() -> void:
	assert_eq(_transfer(_holdings(), "hat", "no-bag").code, ErrorCodes.GRID_UNKNOWN_CONTAINER)
	assert_eq(_transfer(_holdings(), "nope", BACKPACK).code, ErrorCodes.GRID_ITEM_NOT_FOUND)


func test_material_dropped_on_a_bag_stacks_onto_the_stacks_inside() -> void:
	var first := (_transfer(_holdings(), "ore-a", ORE_BAG) as TransferPlan).holdings

	var second := _transfer(first, "ore-b", ORE_BAG) as TransferPlan

	assert_eq(second.moved_count, 40)
	var counts: Array[int] = []
	for bag_entry in second.holdings.get_bag_entries(ORE_BAG):
		counts.append(bag_entry.count)
	assert_eq(counts, [50, 20] as Array[int], "30 + 40 = 70: ein voller Stapel und 20")


func test_a_stack_that_does_not_fit_completely_leaves_the_rest_behind() -> void:
	# Der Erzbeutel hat 20 Felder: 19 Stapel à 50 und ein Stapel mit 30. "ore-b" (40) füllt den
	# Stapel mit 30 auf 50 auf (20 gehen mit), für die übrigen 20 ist kein Feld mehr frei.
	var holdings := _holdings().with_bag_entries(ORE_BAG, _packed_ore_bag(30))

	var outcome := _transfer(holdings, "ore-b", ORE_BAG)

	assert_true(outcome.is_ok, outcome.code)
	var plan := outcome as TransferPlan
	assert_eq(plan.moved_count, 20)
	assert_eq(plan.leftover_count, 20)
	assert_eq(plan.holdings.find_entry("ore-b").count, 20, "der Rest bleibt im Lager")
	assert_eq(plan.holdings.find_entry("part").count, 50)


func test_nothing_moves_when_not_a_single_piece_fits() -> void:
	var holdings := _holdings().with_bag_entries(ORE_BAG, _packed_ore_bag(50))

	var outcome := _transfer(holdings, "ore-a", ORE_BAG)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GRID_NO_SPACE)


func test_a_transfer_does_not_change_the_holdings_it_was_given() -> void:
	var holdings := _holdings()

	_transfer(holdings, "hat", BACKPACK)

	assert_not_null(holdings.find_entry("hat"))
	assert_eq(holdings.get_bag_entries(BACKPACK).size(), 0)
