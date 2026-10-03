extends GutTest

# Neu, ohne TS-Vorlage: inventoryCategories.ts hat in TheIdle keinen Test. Dort ist die Kategorie
# eine Funktion des item_type-Strings, hier eine Funktion der Item-Klasse (Regel 4).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func test_the_slot_cap_is_16_different_items_per_category() -> void:
	assert_eq(InventoryCategory.INVENTORY_SLOT_CAP, 16)


func test_equipment_belongs_to_the_equipment_category() -> void:
	var iron_hat := _game_content.get_item("iron_hat")

	assert_eq(InventoryCategory.category_for_item(iron_hat), InventoryCategory.Category.EQUIPMENT)


func test_ores_and_ingots_belong_to_the_loot_category() -> void:
	for item_id: String in ["raw_ore_copper", "raw_ore_mithril", "ingot_copper", "ingot_mithril"]:
		var item := _game_content.get_item(item_id)

		assert_eq(
			InventoryCategory.category_for_item(item), InventoryCategory.Category.LOOT, item_id
		)
