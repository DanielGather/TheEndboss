extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Gold 4, Etappe 3): Goldstand und die Zeile "Verkaufswert" im Infokasten.

const DisplayScene = preload("res://src/features/shop/gold_display.tscn")
const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")


func _start() -> void:
	var storage: Array[GridItemEntry] = [GridItemEntry.create("hat-1", "gear_head", 0, 0, 0)]
	start_game_with(new_character_with_inventory({}).with_storage_grid(storage))


func test_the_display_follows_the_gold() -> void:
	_start()
	var display := add_child_autofree(DisplayScene.instantiate()) as GoldDisplay
	var label := display.get_node("%AmountLabel") as Label
	assert_eq(label.text, "0 Gold")

	GameState.sell_items(["hat-1"] as Array[String])

	# gear_head steht mit 20 Gold in `loot_values` (gold_config.tres), Qualität Normal.
	assert_eq(label.text, "20 Gold")


func test_the_storage_shows_gold_and_the_tooltip_the_value() -> void:
	_start()
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	assert_not_null(grids.get_node("%GoldDisplay") as GoldDisplay)

	var items := grids.get_node("%StorageBoard").get_node("%Items")
	assert_eq((items.get_child(0) as GridItemView).sale_line, "Verkaufswert: 20 Gold")
	assert_eq((items.get_child(0) as GridItemView).sale_color, Color("f2b84b"), "Goldfarbe")
