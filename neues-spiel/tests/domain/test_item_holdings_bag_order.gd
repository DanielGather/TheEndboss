extends GutTest


# Neu (Daniel 23.11.2026): Einzeln genannte Items sind enger als eine ganze Kategorie. Die
# Essenz-Tasche (6 Essenzen) kommt vor dem Erzbeutel (alles Material), obwohl sie später liegt.
func test_a_bag_for_single_items_comes_before_a_bag_for_a_whole_category() -> void:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("ore-bag", "bag_ore", 0, 0, 0),
		GridItemEntry.create("essence-bag", "bag_essence", 3, 0, 0),
	]

	var insertion := ItemHoldings.create([], storage).with_material_added(
		"essence_small", 3, SaveFixture.load_content()
	)

	var essence_entries := insertion.holdings.get_bag_entries("essence-bag")
	assert_eq(essence_entries.size(), 1)
	assert_eq(essence_entries[0].count, 3)
	assert_eq(insertion.holdings.get_bag_entries("ore-bag").size(), 0)
