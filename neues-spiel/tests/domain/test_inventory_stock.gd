extends GutTest

# Portiert aus inventoryStock.test.ts (TheIdle), 10 Tests, plus Zusätze.
#
# Unterschiede zur Referenz:
# - Die Item-Liste kommt als `GameContent`-Parameter statt aus einem Import.
# - Der Test "rejects an unknown item id" prüft kein console.error mehr: Die Domain loggt nicht
#   (Regel 6), der Aufrufer bekommt `false`.
# Die Tests nutzen die echten Items (ingot_copper, ingot_iron, raw_ore_copper), alle in der
# Kategorie "loot".

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _adjust(
	inventory: Dictionary[String, int],
	item_id: String,
	delta: int,
	slot_cap: int = InventoryCategory.INVENTORY_SLOT_CAP
) -> bool:
	return InventoryStock.adjust_quantity(inventory, item_id, delta, _game_content, slot_cap)


func test_it_adds_to_an_item_the_inventory_already_holds() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 2}

	assert_true(_adjust(inventory, "ingot_copper", 3))
	assert_eq(inventory, {"ingot_copper": 5})


func test_it_opens_a_new_slot_for_an_item_the_inventory_does_not_hold_yet() -> void:
	var inventory: Dictionary[String, int] = {}

	assert_true(_adjust(inventory, "raw_ore_copper", 4))
	assert_eq(inventory, {"raw_ore_copper": 4})


func test_it_subtracts_from_a_held_item_and_keeps_the_slot_at_0() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 3}

	assert_true(_adjust(inventory, "ingot_copper", -3))
	assert_eq(inventory, {"ingot_copper": 0})


func test_it_ignores_a_delta_of_0() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 3}

	assert_false(_adjust(inventory, "ingot_copper", 0))
	assert_eq(inventory, {"ingot_copper": 3})


func test_it_does_not_create_a_slot_when_subtracting_from_an_item_that_is_not_held() -> void:
	var inventory: Dictionary[String, int] = {}

	assert_false(_adjust(inventory, "ingot_copper", -1))
	assert_eq(inventory, {})


func test_it_rejects_an_unknown_item_id_instead_of_writing_it_into_the_inventory() -> void:
	var inventory: Dictionary[String, int] = {}

	assert_false(_adjust(inventory, "does_not_exist", 1))
	assert_eq(inventory, {})


func test_it_discards_a_new_item_once_the_category_holds_the_slot_cap_of_different_items() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 1, "ingot_iron": 1}

	assert_false(_adjust(inventory, "raw_ore_copper", 1, 2))
	assert_eq(inventory, {"ingot_copper": 1, "ingot_iron": 1})


func test_it_still_adds_to_an_item_already_held_when_the_category_is_full() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 1, "ingot_iron": 1}

	assert_true(_adjust(inventory, "ingot_copper", 4, 2))
	assert_eq(inventory["ingot_copper"], 5)


func test_it_does_not_count_slots_that_hold_0_as_occupied() -> void:
	var inventory: Dictionary[String, int] = {"ingot_copper": 0, "ingot_iron": 1}

	assert_true(_adjust(inventory, "raw_ore_copper", 1, 2))
	assert_eq(inventory["raw_ore_copper"], 1)


func test_it_limits_the_number_of_different_items_never_the_quantity_of_one_item() -> void:
	var inventory: Dictionary[String, int] = {}

	assert_true(_adjust(inventory, "raw_ore_copper", 500, 1))
	assert_eq(inventory["raw_ore_copper"], 500)


# Zusätze


func test_an_unknown_id_already_in_the_inventory_does_not_fill_a_slot() -> void:
	var inventory: Dictionary[String, int] = {"does_not_exist": 3, "ingot_copper": 1}

	assert_true(_adjust(inventory, "raw_ore_copper", 1, 2))
	assert_eq(inventory["raw_ore_copper"], 1)
