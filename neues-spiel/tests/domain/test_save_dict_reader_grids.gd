extends SaveReaderTestCase

# Neu, ohne TS-Vorlage: Der Leser (`SaveDictReader`) prüft die Raster und die Mengen-Dictionaries
# von Inventar und Upgrades. Ob die Items existieren, Ausrüstung sind und eine Form haben, prüft
# `SaveContentCheck` (test_save_data_grids.gd); hier geht es nur um die Form des Dokuments.
# Ein Raster-Eintrag hat genau: instance_id, item_id, column, row, rotation_quarter_turns, mirrored,
# count. Die Taschen-Inhalte (`bag_contents`) sind Listen solcher Einträge je Tasche.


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
			"boss-loot-0:warlock_ring@4,0/0",
			"starter-bag-0-bag_ore:bag_ore@5,0/0",
			"stack-0:ingot_copper@0,2/0"
		]
	)


func test_empty_grids_and_no_bag_contents_are_valid() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"] = []
	document["storage_grid"] = []
	document["bag_contents"] = {}
	document["item_upgrades"] = {}
	document["boss_records"] = {}

	var save_data := assert_loaded(read_structure(document))

	assert_eq(save_data.active_grid.size(), 0)
	assert_eq(save_data.storage_grid.size(), 0)
	assert_eq(save_data.holdings.bag_contents.size(), 0)
