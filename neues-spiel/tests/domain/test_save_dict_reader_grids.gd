extends SaveReaderTestCase

# Neu, ohne TS-Vorlage: Der Leser (`SaveDictReader`) prüft die Raster und die Mengen-Dictionaries
# von Inventar und Upgrades. Ob die Items existieren, Ausrüstung sind und eine Form haben, prüft
# `SaveContentCheck` (test_save_data_grids.gd); hier geht es nur um die Form des Dokuments.
# Ein Raster-Eintrag hat genau: instance_id, item_id, column, row, rotation_quarter_turns.


func test_an_inventory_that_is_not_a_dictionary_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["inventory"] = [1, 2, 3]

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "inventory")


func test_an_inventory_quantity_that_is_not_a_number_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["inventory"]["raw_ore_copper"] = "12"

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "inventory.raw_ore_copper"
	)


func test_an_inventory_quantity_that_is_not_a_whole_number_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["inventory"]["ingot_copper"] = 4.5

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "inventory.ingot_copper"
	)


func test_a_negative_inventory_quantity_is_still_read_and_the_content_check_rejects_it() -> void:
	# Negative Mengen sind inhaltlich falsch (SAVE_NEGATIVE_QUANTITY), strukturell aber ganze Zahlen.
	var document := SaveFixture.rich_document()
	document["inventory"]["ingot_copper"] = -3

	var save_data := assert_loaded(read_structure(document))

	assert_eq(save_data.inventory["ingot_copper"], -3)


func test_item_upgrades_that_are_not_a_dictionary_are_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["item_upgrades"] = "none"

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "item_upgrades")


func test_an_item_upgrade_level_that_is_not_a_whole_number_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["crafted-0"] = 1.5

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "item_upgrades.crafted-0"
	)


func test_a_grid_that_is_not_a_list_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["storage_grid"] = {}

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "storage_grid")


func test_a_grid_entry_that_is_not_a_dictionary_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"][0] = "crafted-0"

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "active_grid[0]")


func test_a_grid_entry_without_a_field_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["storage_grid"][1].erase("column")

	var outcome := read_structure(document)

	assert_rejected(outcome, ErrorCodes.SAVE_INVALID_STRUCTURE, "storage_grid[1]")
	assert_string_contains(outcome.message, "column")


func test_a_grid_entry_with_an_unknown_field_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"][0]["flipped"] = true

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "flipped")


func test_a_grid_position_that_is_not_a_whole_number_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"][0]["row"] = 0.5

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "active_grid[0].row"
	)


func test_a_rotation_outside_0_to_3_is_rejected() -> void:
	for wrong_rotation: int in [-1, 4, 90]:
		var document := SaveFixture.rich_document()
		document["active_grid"][0]["rotation_quarter_turns"] = wrong_rotation

		var outcome := read_structure(document)

		assert_rejected(outcome, ErrorCodes.SAVE_INVALID_STRUCTURE, "rotation_quarter_turns")


func test_a_grid_entry_without_an_instance_id_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"][0]["instance_id"] = ""

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "instance_id")


func test_a_grid_entry_without_an_item_id_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["storage_grid"][0]["item_id"] = ""

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "item_id")


func test_a_grid_entry_with_an_item_id_that_is_not_text_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["storage_grid"][0]["item_id"] = 7

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "item_id")


func test_the_order_of_the_grid_entries_is_kept() -> void:
	var save_data := assert_loaded(read_structure(SaveFixture.rich_document()))

	assert_eq(
		GridFixture.describe(save_data.storage_grid),
		[
			"starter-0-iron_hat:iron_hat@0,0/0",
			"crafted-1:copper_gloves@2,0/0",
			"boss-loot-0:warlock_ring@4,0/0"
		]
	)


func test_empty_grids_and_an_empty_inventory_are_valid() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"] = []
	document["storage_grid"] = []
	document["inventory"] = {}
	document["item_upgrades"] = {}
	document["boss_records"] = {}

	var save_data := assert_loaded(read_structure(document))

	assert_eq(save_data.active_grid.size(), 0)
	assert_eq(save_data.storage_grid.size(), 0)
	assert_eq(save_data.inventory.size(), 0)
