extends GutTest

# Neu (PRD Inventar 4.2, 4.5, 6): `ItemHoldings` ist der ganze Besitz (aktives Raster, Lager, Inhalt
# der Taschen). Material liegt als Stapel in den Containern, `count_of` zählt über alle. Beute und
# Schmelz-Ergebnisse (`with_material_added`) gehen erst in passende Taschen (engster Filter zuerst),
# dann ins Lager; Verbrauchen (`with_taken`) holt erst aus den Taschen, dann aus dem Lager.
#
# Erwartete Werte von Hand mit den echten Taschen (`game_content.tres`):
#   Erzbeutel          2 x 2, innen 5 x 4 = 20 Felder, nur Material
#   Lederrucksack      3 x 3, innen 5 x 5 = 25 Felder, Material, Ausrüstung, Schmuck, Rahmen
#   Schmuckschatulle   2 x 1, innen 3 x 3 = 9 Felder, nur Schmuck
# Stapel: Kupfererz 50, Kupferbarren 20.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _content_with_storage(storage_size: Vector2i) -> GameContent:
	var content := SaveFixture.load_content()
	content.inventory_grid_config.storage_grid_size = storage_size
	return content


# Zählen und Suchen


func test_count_of_adds_up_the_stacks_of_every_container() -> void:
	var rich := SaveFixture.rich_save().holdings

	assert_eq(rich.count_of("raw_ore_copper"), 12, "im Erzbeutel")
	assert_eq(rich.count_of("ingot_copper"), 4, "im Lager")
	assert_eq(rich.count_of("gear_head"), 2, "ein Stück aktiv, eines im Lager")
	assert_eq(rich.count_of("does_not_exist"), 0)


func test_the_quantities_list_every_item_with_its_total() -> void:
	var quantities := SaveFixture.rich_save().holdings.get_quantities()

	assert_eq(quantities["raw_ore_copper"], 12)
	assert_eq(quantities["ingot_copper"], 4)
	assert_eq(quantities["bag_ore"], 1)
	assert_false(quantities.has("does_not_exist"))


func test_find_entry_looks_into_the_active_grid_the_storage_and_the_bags() -> void:
	var rich := SaveFixture.rich_save().holdings

	assert_eq(rich.find_entry("crafted-0").item_id, "gear_head")
	assert_eq(rich.find_entry("crafted-1").item_id, "gear_hands")
	assert_eq(rich.find_entry("stack-1").item_id, "raw_ore_copper")
	assert_null(rich.find_entry("nope"))
	assert_true(rich.has_instance("stack-1"))
	assert_false(rich.has_instance("nope"))


func test_get_all_entries_lists_active_storage_then_bags() -> void:
	var rich := SaveFixture.rich_save().holdings

	var instance_ids: Array[String] = []
	for container_entry in rich.get_all_entries():
		instance_ids.append(container_entry.instance_id)

	assert_eq(instance_ids[0], "crafted-0")
	assert_eq(instance_ids[instance_ids.size() - 1], "stack-1")
	assert_eq(instance_ids.size(), 7)


# Instanzen entfernen und Container ersetzen


func test_without_instance_removes_it_from_the_container_it_lies_in() -> void:
	var rich := SaveFixture.rich_save().holdings

	assert_eq(rich.without_instance("crafted-0").active_grid.size(), 0)
	assert_eq(rich.without_instance("crafted-1").storage_grid.size(), 4)
	assert_eq(rich.without_instance("stack-1").get_bag_entries("starter-bag-0-bag_ore").size(), 0)


func test_removing_a_bag_takes_its_contents_with_it() -> void:
	var rich := SaveFixture.rich_save().holdings

	var without_bag := rich.without_instance("starter-bag-0-bag_ore")

	assert_eq(without_bag.count_of("raw_ore_copper"), 0)
	assert_false(without_bag.bag_contents.has("starter-bag-0-bag_ore"))


func test_removing_an_unknown_instance_changes_nothing() -> void:
	var rich := SaveFixture.rich_save().holdings

	var same := rich.without_instance("nope")

	assert_eq(same.get_all_entries().size(), rich.get_all_entries().size())


func test_an_empty_bag_has_no_entry_in_the_contents() -> void:
	var rich := SaveFixture.rich_save().holdings

	var emptied := rich.with_bag_entries("starter-bag-0-bag_ore", [] as Array[GridItemEntry])

	assert_false(emptied.bag_contents.has("starter-bag-0-bag_ore"))
	assert_eq(emptied.get_bag_entries("starter-bag-0-bag_ore").size(), 0)
	assert_true(rich.bag_contents.has("starter-bag-0-bag_ore"), "das Original bleibt")


# Ausrüstung ins Lager


func test_equipment_goes_to_the_first_free_spot_of_the_storage() -> void:
	var outcome := ItemHoldings.create_empty().add_equipment_to_storage(
		"gear_head", "crafted-9", "FULL", "voll", _content
	)

	assert_true(outcome.is_ok, outcome.code)
	var storage := (outcome as HoldingsAddition).holdings.storage_grid
	assert_eq(GridFixture.describe(storage), ["crafted-9:gear_head@0,0/0"])


func test_equipment_with_no_room_fails_with_the_given_code() -> void:
	var content := _content_with_storage(Vector2i(1, 1))

	var outcome := ItemHoldings.create_empty().add_equipment_to_storage(
		"gear_head", "crafted-9", "STORAGE_FULL", "Das Lager ist voll", content
	)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, "STORAGE_FULL")
	assert_eq(outcome.message, "Das Lager ist voll")
