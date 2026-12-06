extends SaveReaderTestCase

# Neu (PRD Inventar 4.2, 6): `SaveData.from_dict` prüft die Container seit Schema 7 gegen den Filter
# und die Stapelgröße: nur Ausrüstung, Schmuck und Rahmen im aktiven Raster, keine Tasche in einer
# Tasche, Material nur dort, wo der Filter es erlaubt, eine Stückzahl zwischen 1 und der
# Stapelgröße, und ein Inhalt gehört zu einer Tasche im Lager. Die übrigen Prüfungen der Raster
# stehen in test_save_data_grids.gd.


func test_a_material_in_the_active_grid_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"][0]["item_id"] = "ingot_copper"

	assert_rejected(read_document(document), ErrorCodes.SAVE_CONTAINER_REJECTS_ITEM, "ingot_copper")


func test_a_material_in_the_storage_is_accepted() -> void:
	assert_loaded(read_document(SaveFixture.rich_document()))


func test_a_bag_in_the_active_grid_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"][0]["item_id"] = "bag_ore"

	assert_rejected(read_document(document), ErrorCodes.SAVE_CONTAINER_REJECTS_ITEM, "bag_ore")


func test_a_bag_inside_a_bag_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"]["starter-bag-0-bag_ore"][0]["item_id"] = "bag_ore"

	assert_rejected(read_document(document), ErrorCodes.SAVE_CONTAINER_REJECTS_ITEM, "bag_ore")


func test_a_gear_item_in_the_ore_bag_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"]["starter-bag-0-bag_ore"][0]["item_id"] = "gear_head"

	assert_rejected(read_document(document), ErrorCodes.SAVE_CONTAINER_REJECTS_ITEM, "gear_head")


func test_the_contents_of_a_bag_that_is_not_in_the_storage_are_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"]["no-such-bag"] = document["bag_contents"]["starter-bag-0-bag_ore"]
	document["bag_contents"]["no-such-bag"][0] = {
		"instance_id": "stack-1x",
		"item_id": "raw_ore_copper",
		"column": 0,
		"row": 0,
		"rotation_quarter_turns": 0,
		"mirrored": false,
		"count": 1
	}

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_BAG_CONTENTS_UNKNOWN_BAG, "no-such-bag"
	)


func test_a_stack_above_the_stack_size_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"]["starter-bag-0-bag_ore"][0]["count"] = 51

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_STACK_COUNT, "raw_ore_copper")


func test_a_stack_of_exactly_the_stack_size_is_accepted() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"]["starter-bag-0-bag_ore"][0]["count"] = 50

	assert_loaded(read_document(document))


func test_an_equipment_item_with_more_than_one_piece_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["storage_grid"][0]["count"] = 2

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_STACK_COUNT, "gear_head")


func test_a_stack_id_the_counter_has_not_reached_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["next_stack_number"] = 1

	assert_rejected(read_document(document), ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED, "stack-1")
