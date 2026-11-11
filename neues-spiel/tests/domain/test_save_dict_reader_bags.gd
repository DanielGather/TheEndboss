extends SaveReaderTestCase

# Neu (PRD Inventar 6): Der Leser (`SaveDictReader`) prüft die Taschen-Inhalte (`bag_contents`), die
# Stückzahl (`count`) der Einträge und den Zähler der Stapel-IDs (`next_stack_number`). Ob die Items
# in den Filter ihres Containers passen, prüft `SaveContentCheck` (test_save_data_containers.gd).

const BAG_ID: String = "starter-bag-0-bag_ore"


func test_bag_contents_that_are_not_a_dictionary_are_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"] = [1, 2, 3]

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "bag_contents")


func test_the_contents_of_one_bag_that_are_not_a_list_are_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"][BAG_ID] = {}

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "bag_contents.%s" % BAG_ID
	)


func test_an_empty_bag_has_no_entry_in_the_document() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"][BAG_ID] = []

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "leere Tasche")


func test_a_stack_count_that_is_not_a_number_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"][BAG_ID][0]["count"] = "12"

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "%s[0].count" % BAG_ID
	)


func test_a_stack_count_that_is_not_a_whole_number_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["storage_grid"][4]["count"] = 4.5

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "storage_grid[4].count"
	)


func test_a_stack_count_below_1_is_rejected() -> void:
	for wrong_count: int in [0, -3]:
		var document := SaveFixture.rich_document()
		document["storage_grid"][4]["count"] = wrong_count

		assert_rejected(
			read_structure(document), ErrorCodes.SAVE_INVALID_STACK_COUNT, "storage_grid[4].count"
		)


func test_a_negative_stack_counter_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["next_stack_number"] = -1

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "next_stack_number"
	)


func test_the_contents_of_a_bag_are_read_with_their_stack_count() -> void:
	var save_data := assert_loaded(read_structure(SaveFixture.rich_document()))

	var bag_entries := save_data.holdings.get_bag_entries(BAG_ID)

	assert_eq(bag_entries.size(), 1)
	assert_eq(bag_entries[0].item_id, "raw_ore_copper")
	assert_eq(bag_entries[0].count, 12)
