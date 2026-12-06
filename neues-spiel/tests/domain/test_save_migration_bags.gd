extends SaveReaderTestCase

# Neu (PRD Inventar 6): Die Starter-Taschen bekommt nur ein neuer Charakter
# (`InventoryGrid.build_starter_storage_grid`). Die Umstellung von Schema-Version 6 auf 7, die sie
# älteren Spielständen nachreichte, ist mit der Kette der Migrationen am 06.12.2026 entfallen.


## Der echte Inhalt mit den drei Starter-Taschen.
func _content_with_starter_bags() -> GameContent:
	var content := SaveFixture.load_content()
	content.inventory_grid_config.starter_bag_item_ids = (
		["bag_ore", "bag_leather_backpack", "bag_jewelry_box"] as Array[String]
	)
	return content


func test_loading_a_current_document_adds_no_starter_bags() -> void:
	var content := _content_with_starter_bags()

	var save_data := assert_loaded(read_document(SaveFixture.rich_document(), content))

	assert_eq(save_data.storage_grid.size(), 5, "wie im Dokument")
