extends SaveReaderTestCase

# Neu (PRD Inventar 6): Die Umstellung von Schema-Version 6 auf 7. `SaveMigration` benennt das
# Mengen-Inventar um (`legacy_inventory`) und ergänzt `count`, `bag_contents` und
# `next_stack_number`; danach legt `SaveInventoryMigration` die alten Mengen als Stapel in Taschen
# und Lager und gibt dem Spielstand die Starter-Taschen. Die älteren Stufen stehen in
# test_save_migration.gd.


## Ein Spielstand, wie ihn die Version 6 geschrieben hat: kein `count`, keine Taschen, ein
## Mengen-Inventar.
func _version_6_document() -> Dictionary:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 6
	document.erase("bag_contents")
	document.erase("next_stack_number")
	document["storage_grid"].resize(3)
	for grid_key: String in ["active_grid", "storage_grid"]:
		for grid_entry: Dictionary in document[grid_key]:
			grid_entry.erase("count")
	document["inventory"] = {"raw_ore_copper": 120, "ingot_copper": 4, "ingot_iron": 0}
	return document


## Der echte Inhalt mit den drei Starter-Taschen.
func _content_with_starter_bags() -> GameContent:
	var content := SaveFixture.load_content()
	content.inventory_grid_config.starter_bag_item_ids = (
		["bag_ore", "bag_leather_backpack", "bag_jewelry_box"] as Array[String]
	)
	return content


func test_the_migration_to_version_7_renames_the_inventory_and_adds_the_new_fields() -> void:
	var upgraded: Dictionary = SaveMigration.upgrade(_version_6_document())

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_false(upgraded.has("inventory"))
	assert_eq(
		upgraded["legacy_inventory"], {"raw_ore_copper": 120, "ingot_copper": 4, "ingot_iron": 0}
	)
	assert_eq(upgraded["bag_contents"], {})
	assert_eq(upgraded["next_stack_number"], 0)
	assert_eq(upgraded["storage_grid"][0]["count"], 1)
	assert_eq(upgraded["active_grid"][0]["count"], 1)


func test_the_migration_to_version_7_is_idempotent() -> void:
	var once: Dictionary = SaveMigration.upgrade(_version_6_document())

	assert_eq(SaveMigration.upgrade(once), once)


func test_a_version_6_document_gets_the_starter_bags_in_the_storage() -> void:
	var content := _content_with_starter_bags()

	var save_data := assert_loaded(read_document(_version_6_document(), content))

	var bag_ids: Array[String] = []
	for storage_entry in save_data.storage_grid:
		if content.get_item(storage_entry.item_id) is BagItemDef:
			bag_ids.append(storage_entry.instance_id)
	assert_eq(
		bag_ids,
		(
			[
				"starter-bag-0-bag_ore",
				"starter-bag-1-bag_leather_backpack",
				"starter-bag-2-bag_jewelry_box"
			]
			as Array[String]
		)
	)


func test_the_old_materials_become_stacks_in_the_ore_bag() -> void:
	var content := _content_with_starter_bags()

	var save_data := assert_loaded(read_document(_version_6_document(), content))

	assert_eq(save_data.holdings.count_of("raw_ore_copper"), 120)
	assert_eq(save_data.holdings.count_of("ingot_copper"), 4)
	assert_eq(save_data.holdings.count_of("ingot_iron"), 0, "ein Slot mit Menge 0 wird kein Stapel")
	var ore_counts: Array[int] = []
	for bag_entry in save_data.holdings.get_bag_entries("starter-bag-0-bag_ore"):
		if bag_entry.item_id == "raw_ore_copper":
			ore_counts.append(bag_entry.count)
	assert_eq(ore_counts, [50, 50, 20] as Array[int], "Stapelgröße Erz: 50")
	for storage_entry in save_data.storage_grid:
		assert_false(content.get_item(storage_entry.item_id) is StackableItemDef, "nichts im Lager")


func test_a_migrated_document_keeps_its_equipment_and_upgrades() -> void:
	var save_data := assert_loaded(
		read_document(_version_6_document(), _content_with_starter_bags())
	)

	assert_eq(GridFixture.describe(save_data.active_grid), ["crafted-0:iron_hat@0,0/0"])
	assert_eq(save_data.item_upgrades, {"crafted-0": 2, "boss-loot-0": 1})
	assert_eq(save_data.holdings.count_of("copper_gloves"), 1)


func test_a_migrated_save_is_valid_and_survives_the_round_trip() -> void:
	var content := _content_with_starter_bags()
	var migrated := assert_loaded(read_document(_version_6_document(), content))

	var reloaded := assert_loaded(
		read_document(SaveFixture.through_json(migrated.to_dict()), content)
	)

	assert_eq(reloaded.to_dict(), migrated.to_dict())


func test_a_document_that_is_already_version_7_gets_no_starter_bags() -> void:
	var content := _content_with_starter_bags()

	var save_data := assert_loaded(read_document(SaveFixture.rich_document(), content))

	assert_eq(save_data.storage_grid.size(), 5, "wie im Dokument")
