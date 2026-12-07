extends GutTest

# Neu, ohne TS-Vorlage (Wunsch von Daniel, 24.11.2026): „Alles einsammeln“ im Erzbeutel (Erz stapelt
# bis 50, innen 5 x 4).

const ORE_BAG: String = "ore-bag"
const OTHER_BAG: String = "ore-bag-2"
const BACKPACK: String = "backpack"
const SMELTER: String = "smelter"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


## Lager: zwei Erzbeutel, Rucksack, Ofen, 30 Kupfererz, 5 Knochenstaub, 2 kleine
## Essenzen; im Rucksack 40 Kupfererz, im
## zweiten Erzbeutel 7, in der Eingabe des Ofens 9.
func _holdings() -> ItemHoldings:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create(ORE_BAG, "bag_ore", 0, 0, 0),
		GridItemEntry.create(OTHER_BAG, "bag_ore", 2, 0, 0),
		GridItemEntry.create(BACKPACK, "bag_leather_backpack", 4, 0, 0),
		GridItemEntry.create(SMELTER, "station_smelter", 7, 0, 0),
		GridItemEntry.create("loose", "raw_ore_copper", 0, 5, 0, false, 30),
		GridItemEntry.create("bone", "bone_dust", 1, 5, 0, false, 5),
		GridItemEntry.create("essence", "essence_small", 2, 5, 0, false, 2),
	]
	var pack: Array[GridItemEntry] = [
		GridItemEntry.create("packed", "raw_ore_copper", 0, 0, 0, false, 40)
	]
	var other: Array[GridItemEntry] = [
		GridItemEntry.create("other", "raw_ore_copper", 0, 0, 0, false, 7)
	]
	var bay: Array[GridItemEntry] = [
		GridItemEntry.create("bay", "raw_ore_copper", 0, 0, 0, false, 9)
	]
	return (
		ItemHoldings
		. create([] as Array[GridItemEntry], storage, {}, 10)
		. with_bag_entries(BACKPACK, pack)
		. with_bag_entries(OTHER_BAG, other)
		. with_bag_entries(ContainerIds.of_compartment(SMELTER, _input_name()), bay)
	)


func _input_name() -> String:
	return (_content.get_item("station_smelter") as StationItemDef).compartments[0].id


func _plan(holdings: ItemHoldings) -> Outcome:
	return BagCollect.plan_collect(holdings, ORE_BAG, _content)


func _count_in(holdings: ItemHoldings, container_id: String) -> int:
	var total := 0
	for grid_entry in holdings.get_container_entries(container_id):
		if grid_entry.item_id == "raw_ore_copper":
			total += grid_entry.count
	return total


func test_ore_from_storage_and_backpack_moves_into_the_pouch() -> void:
	var outcome := _plan(_holdings())

	assert_true(outcome.is_ok, outcome.message)
	var plan := outcome as BulkTransferPlan
	assert_eq(plan.moved_count, 75)
	assert_eq(plan.leftover_count, 0)
	assert_eq(_count_in(plan.holdings, ORE_BAG), 70)
	assert_eq(plan.holdings.get_bag_entries(ORE_BAG).size(), 3, "50 + 20 Erz, 5 Knochenstaub")
	assert_eq(_count_in(plan.holdings, ContainerIds.STORAGE), 0)
	assert_eq(_count_in(plan.holdings, BACKPACK), 0)


func test_other_pouch_station_and_essences_stay() -> void:
	var plan := _plan(_holdings()) as BulkTransferPlan

	assert_eq(_count_in(plan.holdings, OTHER_BAG), 7)
	assert_eq(plan.holdings.find_entry("bay").count, 9)
	assert_eq(plan.holdings.find_container_id("essence"), ContainerIds.STORAGE)


func test_what_does_not_fit_stays() -> void:
	var packed: Array[GridItemEntry] = []
	for index in 20:
		packed.append(
			GridItemEntry.create(
				"full-%d" % index,
				"raw_ore_copper",
				index % 5,
				int(index / 5.0),
				0,
				false,
				50 if index < 19 else 40
			)
		)
	var plan := _plan(_holdings().with_bag_entries(ORE_BAG, packed)) as BulkTransferPlan

	assert_eq(plan.moved_count, 10)
	assert_eq(plan.leftover_count, 65)
	assert_eq(plan.holdings.find_entry("loose").count, 20)
	assert_eq(_plan(plan.holdings).code, ErrorCodes.GRID_NO_SPACE)


func test_nothing_outside_and_other_bags_are_refused() -> void:
	var done := (_plan(_holdings()) as BulkTransferPlan).holdings

	assert_eq(_plan(done).code, ErrorCodes.BAG_COLLECT_NOTHING)
	for bag_id: String in [BACKPACK, SMELTER, "gibt-es-nicht"]:
		assert_eq(
			BagCollect.plan_collect(_holdings(), bag_id, _content).code,
			ErrorCodes.BAG_COLLECT_NOT_POSSIBLE
		)


func test_every_material_except_essences_is_collected() -> void:
	for item in _content.items:
		if not item is StackableItemDef:
			continue
		var storage: Array[GridItemEntry] = [
			GridItemEntry.create(ORE_BAG, "bag_ore", 0, 0, 0),
			GridItemEntry.create("loose", item.id, 5, 5, 0, false, 1),
		]
		var outcome := _plan(ItemHoldings.create([] as Array[GridItemEntry], storage, {}, 10))
		var is_essence := _content.essence_config.get_essence(item.id) != null
		assert_eq(outcome.is_ok, not is_essence, item.id)


func test_the_button_needs_a_text() -> void:
	var broken := BagItemDef.new()
	broken.collects_material = true
	assert_has(broken.validate(), "collect_button_text fehlt.")
