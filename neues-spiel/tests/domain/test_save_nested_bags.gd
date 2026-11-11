extends SaveReaderTestCase

# Neu: Ein Erzbeutel im Lederrucksack überlebt das Speichern und Laden mit seinem Inhalt. Der
# Inhalt der inneren Tasche steht wie jeder andere unter ihrer Instanz-ID in `bag_contents`.

const ORE_BAG := "ore-bag"
const BACKPACK := "backpack"


func _nested_save() -> SaveData:
	var content := SaveFixture.load_content()
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create(BACKPACK, "bag_leather_backpack", 0, 0, 0)
	]
	var inside_backpack: Array[GridItemEntry] = [GridItemEntry.create(ORE_BAG, "bag_ore", 1, 1, 0)]
	var inside_ore_bag: Array[GridItemEntry] = [
		GridItemEntry.create("stack-0", "raw_ore_copper", 0, 0, 0, false, 12)
	]
	var holdings := (
		ItemHoldings
		. create([], storage, {}, 1)
		. with_bag_entries(BACKPACK, inside_backpack)
		. with_bag_entries(ORE_BAG, inside_ore_bag)
	)
	return SaveData.create_new(content).with_holdings(holdings)


func test_a_bag_inside_a_bag_survives_the_roundtrip_with_its_contents() -> void:
	var loaded := assert_loaded(read_document(_nested_save().to_dict()))

	assert_eq(loaded.holdings.find_container_id(ORE_BAG), BACKPACK)
	assert_eq(loaded.holdings.get_bag_entries(ORE_BAG)[0].count, 12)
	assert_eq(loaded.holdings.count_of("raw_ore_copper"), 12)


func test_a_backpack_inside_the_ore_bag_is_rejected_on_load() -> void:
	var content := SaveFixture.load_content()
	var storage: Array[GridItemEntry] = [GridItemEntry.create(ORE_BAG, "bag_ore", 0, 0, 0)]
	var inside: Array[GridItemEntry] = [
		GridItemEntry.create(BACKPACK, "bag_leather_backpack", 0, 0, 0)
	]
	var holdings := ItemHoldings.create([], storage).with_bag_entries(ORE_BAG, inside)
	var save_data := SaveData.create_new(content).with_holdings(holdings)

	var outcome := read_document(save_data.to_dict())

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_CONTAINER_REJECTS_ITEM)
