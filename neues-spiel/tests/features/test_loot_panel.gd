extends UiStateTestCase

# Portiert aus LootPanel.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): Alles, was
# keine Ausrüstung ist (Rohstoffe, Barren, Beute), liegt in einem festen Raster aus 16 Slots, damit
# die Grenze auf einen Blick zu sehen ist; darunter "n / 16 Slots belegt". Nur Items mit Menge über
# 0 erscheinen (`useOwnedItems`). Neu: Die Reihenfolge ist die der Item-Liste im Inhalt, nicht die
# der Einträge im Inventar (nach dem Laden sortiert JSON die Schlüssel, die Slots sprängen sonst).
#
# Vor dem Laden ("noch nicht geladen", Beschluss 35) zeigt das Panel 16 leere Slots.

const LootPanelScene = preload("res://src/features/loot/loot_panel.tscn")


func _build_panel() -> LootPanel:
	return add_child_autofree(LootPanelScene.instantiate()) as LootPanel


func _slot(panel: LootPanel, index: int) -> LootSlot:
	return panel.get_node("%SlotGrid").get_child(index) as LootSlot


func _slot_name(panel: LootPanel, index: int) -> String:
	return (_slot(panel, index).get_node("%NameLabel") as Label).text


func _slot_quantity(panel: LootPanel, index: int) -> String:
	return (_slot(panel, index).get_node("%QuantityLabel") as Label).text


func _count_text(panel: LootPanel) -> String:
	return (panel.get_node("%CountLabel") as Label).text


func test_there_are_always_sixteen_slots() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))

	assert_eq(panel.get_node("%SlotGrid").get_child_count(), 16)


func test_an_empty_inventory_shows_no_items_and_zero_of_sixteen() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))

	assert_eq(_count_text(panel), "0 / 16 Slots belegt")
	for index in 16:
		assert_true(_slot(panel, index).is_empty(), "Slot %d" % index)


func test_the_items_fill_the_first_slots_with_name_and_quantity() -> void:
	var panel := _build_panel()

	start_game_with(new_character_with_inventory({"raw_ore_copper": 34, "ingot_iron": 5}))

	assert_eq(_slot_name(panel, 0), "Kupfererz")
	assert_eq(_slot_quantity(panel, 0), "×34")
	assert_eq(_slot_name(panel, 1), "Eisenbarren")
	assert_eq(_slot_quantity(panel, 1), "×5")
	assert_true(_slot(panel, 2).is_empty())
	assert_eq(_count_text(panel), "2 / 16 Slots belegt")


func test_the_order_is_the_one_of_the_content_not_of_the_inventory() -> void:
	var panel := _build_panel()
	# Im Inventar steht der Barren zuerst, im Inhalt kommt das Erz vor den Barren.
	var inventory: Dictionary[String, int] = {}
	inventory["ingot_copper"] = 1
	inventory["raw_ore_iron"] = 2

	start_game_with(new_character_with_inventory(inventory))

	assert_eq(_slot_name(panel, 0), "Eisenerz")
	assert_eq(_slot_name(panel, 1), "Kupferbarren")


func test_an_item_with_quantity_zero_is_not_shown() -> void:
	var panel := _build_panel()

	start_game_with(new_character_with_inventory({"ingot_iron": 0, "ingot_copper": 3}))

	assert_eq(_slot_name(panel, 0), "Kupferbarren")
	assert_true(_slot(panel, 1).is_empty())
	assert_eq(_count_text(panel), "1 / 16 Slots belegt")


func test_each_slot_has_the_name_as_tooltip() -> void:
	var panel := _build_panel()

	start_game_with(new_character_with_inventory({"raw_ore_copper": 3}))

	assert_eq(_slot(panel, 0).tooltip_text, "Kupfererz")


func test_the_panel_updates_when_the_inventory_changes() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 10}))

	GameState.collect_dungeon_loot({"raw_ore_copper": 5, "raw_ore_mithril": 2})

	assert_eq(_slot_quantity(panel, 0), "×15")
	assert_eq(_slot_name(panel, 1), "Mithril-Erz")
	assert_eq(_count_text(panel), "2 / 16 Slots belegt")


func test_a_slot_is_emptied_again_when_its_item_is_used_up() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 10}))

	GameState.craft_smelting_recipe("smelt_ingot_copper")

	# 10 Kupfererz weg (Menge 0, nicht mehr gezeigt), 1 Kupferbarren dazu.
	assert_eq(_slot_name(panel, 0), "Kupferbarren")
	assert_true(_slot(panel, 1).is_empty())
	assert_eq(_count_text(panel), "1 / 16 Slots belegt")


func test_before_the_game_is_loaded_all_slots_are_empty_and_it_says_so() -> void:
	var panel := _build_panel()

	assert_eq(_count_text(panel), "Noch nicht geladen")
	for index in 16:
		assert_true(_slot(panel, index).is_empty())


func test_the_panel_fills_when_the_game_is_loaded_after_it_was_built() -> void:
	var panel := _build_panel()
	assert_eq(_count_text(panel), "Noch nicht geladen")

	start_game_with(new_character_with_inventory({"raw_ore_iron": 1}))

	assert_eq(_slot_name(panel, 0), "Eisenerz")
	assert_eq(_count_text(panel), "1 / 16 Slots belegt")


func test_a_panel_built_after_the_game_started_shows_the_state_at_once() -> void:
	start_game_with(new_character_with_inventory({"raw_ore_iron": 4}))

	var panel := _build_panel()

	assert_eq(_slot_name(panel, 0), "Eisenerz")
	assert_eq(_slot_quantity(panel, 0), "×4")


func test_after_a_load_failure_there_is_nothing_to_show() -> void:
	var panel := _build_panel()
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")
	GameState.start()
	assert_push_error("SAVE_FILE_CORRUPT")

	assert_eq(_count_text(panel), "Noch nicht geladen")
	assert_true(_slot(panel, 0).is_empty())


func test_the_panel_shows_a_new_character_after_a_reset() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 10}))

	GameState.reset_progress()

	assert_eq(_count_text(panel), "0 / 16 Slots belegt")
