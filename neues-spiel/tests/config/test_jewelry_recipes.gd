extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 7 und 9): die Ausgabe-Prüfung des Juweliers. Ein
# Juwelier-Rezept darf einen Rahmen oder Schmuck (Slot RING oder NECK) ergeben, andere Ausrüstung
# bleibt verboten.

const SLOT := GridEquipmentItemDef.EquipmentSlot

# Die Rezepte des Schmucks (PRD Juwelier v2, Abschnitt 3): Kupferring Level 1, 2 Kupferbarren,
# 10 XP; Kupferkette Level 3, 3 Barren, 15 XP; Kupfer-Siegelring Level 8, 4 Barren, 20 XP.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

# Zeile: Rezept-ID, Ausgabe-Item, Level, XP, Menge Kupferbarren.
const EXPECTED_RECIPES: Array[Array] = [
	["craft_copper_ring", "copper_ring", 1, 10, 2],
	["craft_copper_necklace", "copper_necklace", 3, 15, 3],
	["craft_copper_signet_ring", "copper_signet_ring", 8, 20, 4],
]


func _build_equipment(item_slot: GridEquipmentItemDef.EquipmentSlot) -> GridEquipmentItemDef:
	var equipment := GridEquipmentItemDef.new()
	equipment.id = "test_item"
	equipment.equipment_slot = item_slot
	return equipment


func test_a_frame_is_a_valid_jewelcrafting_output() -> void:
	var frame_item := load("res://src/config/items/copper_setting_frame.tres") as ItemDef

	assert_eq(JewelcraftingRecipeDef.new().describe_output_problem(frame_item), "")


func test_a_ring_and_a_necklace_are_valid_jewelcrafting_outputs() -> void:
	var recipe := JewelcraftingRecipeDef.new()

	assert_eq(recipe.describe_output_problem(_build_equipment(SLOT.RING)), "")
	assert_eq(recipe.describe_output_problem(_build_equipment(SLOT.NECK)), "")


func test_other_equipment_is_not_a_valid_jewelcrafting_output() -> void:
	var recipe := JewelcraftingRecipeDef.new()

	for other_slot: GridEquipmentItemDef.EquipmentSlot in [SLOT.HEAD, SLOT.FEET, SLOT.WEAPON]:
		var problem := recipe.describe_output_problem(_build_equipment(other_slot))
		assert_string_contains(problem, "weder Rahmen noch Schmuck")
		assert_string_contains(problem, "test_item")


func test_a_stackable_item_is_not_a_valid_jewelcrafting_output() -> void:
	var stackable := load("res://src/config/items/ingot_copper.tres") as ItemDef

	var problem := JewelcraftingRecipeDef.new().describe_output_problem(stackable)

	assert_string_contains(problem, "weder Rahmen noch Schmuck")


func test_the_game_content_accepts_a_ring_recipe_and_rejects_a_boots_recipe() -> void:
	var content := ContentFixture.build_content()
	content.items.append(load("res://src/config/items/copper_ring.tres") as ItemDef)
	content.items.append(load("res://src/config/items/copper_boots.tres") as ItemDef)

	content.jewelcrafting_recipes = [_build_recipe("copper_ring")]
	var ring_problems := " ".join(content.validate())
	content.jewelcrafting_recipes = [_build_recipe("copper_boots")]
	var boots_problems := " ".join(content.validate())

	assert_false(ring_problems.contains("weder Rahmen noch Schmuck"), ring_problems)
	assert_string_contains(boots_problems, "Juwelier-Rezept")
	assert_string_contains(boots_problems, "weder Rahmen noch Schmuck")


func _build_recipe(output_item_id: String) -> JewelcraftingRecipeDef:
	var recipe := JewelcraftingRecipeDef.new()
	recipe.id = "craft_%s" % output_item_id
	recipe.output_item_id = output_item_id
	recipe.xp_reward = 5
	recipe.inputs = [RecipeInput.create("ingot_copper", 1)]
	return recipe


func test_the_jewelry_recipes_have_the_values_of_the_prd() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	for expected: Array in EXPECTED_RECIPES:
		var recipe := content.get_jewelcrafting_recipe(expected[0])
		assert_not_null(recipe, expected[0])
		if recipe == null:
			continue
		assert_eq(recipe.output_item_id, expected[1], expected[0])
		assert_eq(recipe.required_level, expected[2], expected[0])
		assert_eq(recipe.xp_reward, expected[3], expected[0])
		assert_eq(recipe.inputs.size(), 1, expected[0])
		assert_eq(recipe.inputs[0].item_id, "ingot_copper", expected[0])
		assert_eq(recipe.inputs[0].quantity, expected[4], expected[0])
		assert_eq(recipe.get_output_quantity(), 1, expected[0])
		assert_eq(recipe.validate(), [] as Array[String], expected[0])


func test_the_real_game_content_with_the_jewelry_recipes_is_valid() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.jewelcrafting_recipes.size(), 22)
	assert_eq(content.validate(), [] as Array[String])
