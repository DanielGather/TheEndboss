extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 7 und 9; geändert mit PRD Item-Affixe 5): die
# Ausgabe-Prüfung des Juweliers. Ein Juwelier-Rezept darf nur noch einen Rahmen ergeben. Schmuck
# (Slot RING oder NECK) fällt im Dungeon mit gewürfelten Werten und Qualität; ein Rezept gäbe ihm
# weder das eine noch das andere, also ist es wie jede andere Ausrüstung abgelehnt.

const SLOT := GridEquipmentItemDef.EquipmentSlot


func _build_equipment(item_slot: GridEquipmentItemDef.EquipmentSlot) -> GridEquipmentItemDef:
	var equipment := GridEquipmentItemDef.new()
	equipment.id = "test_item"
	equipment.equipment_slot = item_slot
	return equipment


func test_a_frame_is_a_valid_jewelcrafting_output() -> void:
	var frame_item := load("res://src/config/items/copper_setting_frame.tres") as ItemDef

	assert_eq(JewelcraftingRecipeDef.new().describe_output_problem(frame_item), "")


func test_equipment_without_a_frame_is_not_a_valid_jewelcrafting_output() -> void:
	var recipe := JewelcraftingRecipeDef.new()

	for other_slot: GridEquipmentItemDef.EquipmentSlot in [
		SLOT.RING, SLOT.NECK, SLOT.HEAD, SLOT.FEET, SLOT.WEAPON
	]:
		var problem := recipe.describe_output_problem(_build_equipment(other_slot))
		assert_string_contains(problem, "kein Rahmen")
		assert_string_contains(problem, "test_item")


func test_a_stackable_item_is_not_a_valid_jewelcrafting_output() -> void:
	var stackable := load("res://src/config/items/ingot_copper.tres") as ItemDef

	var problem := JewelcraftingRecipeDef.new().describe_output_problem(stackable)

	assert_string_contains(problem, "kein Rahmen")


func test_a_jewelcrafting_recipe_makes_one_piece() -> void:
	assert_eq(JewelcraftingRecipeDef.new().get_output_quantity(), 1)


func test_the_game_content_rejects_a_ring_recipe_and_a_boots_recipe() -> void:
	var content := ContentFixture.build_content()
	content.items.append(load("res://src/config/items/gear_ring.tres") as ItemDef)
	content.items.append(load("res://src/config/items/gear_feet.tres") as ItemDef)

	for item_id: String in ["gear_ring", "gear_feet"]:
		content.jewelcrafting_recipes = [
			ContentFixture.build_jewelcrafting_recipe(
				"craft_%s" % item_id, item_id, "ingot_copper", 1
			)
		]
		var problems := " ".join(content.validate())

		assert_string_contains(problems, "Juwelier-Rezept", item_id)
		assert_string_contains(problems, "kein Rahmen", item_id)
