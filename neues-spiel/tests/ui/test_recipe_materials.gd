extends GutTest

# Portiert aus RecipeMaterials.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): das
# benötigte Material eines Rezepts, je Zutat Symbol, Name und "vorhanden / benötigt". Was fehlt, ist
# rot (`recipe-materials__entry--missing`). Eine Zutat mit unbekannter Item-ID zeigt die ID statt
# des Namens und kein Symbol (`material?.name ?? input.item_id`).
#
# Echtes Rezept aus `recipes.config.ts`: Kupferbarren = 10 Kupfererz.

const RecipeMaterialsScene = preload("res://src/ui/recipe_materials.tscn")

var game_content: GameContent
var materials: RecipeMaterials


func before_all() -> void:
	game_content = load("res://src/config/game_content.tres") as GameContent


func before_each() -> void:
	materials = add_child_autofree(RecipeMaterialsScene.instantiate()) as RecipeMaterials


func _inputs_of(recipe_id: String) -> Array[RecipeInput]:
	return game_content.get_smelting_recipe(recipe_id).inputs


func _entry_label(index: int, node_name: String) -> Label:
	return materials.get_child(index).get_node("%" + node_name) as Label


func test_it_shows_name_and_available_over_needed() -> void:
	var available: Dictionary[String, int] = {"raw_ore_copper": 4}

	materials.show_materials(_inputs_of("smelt_ingot_copper"), game_content, available)

	assert_eq(materials.get_child_count(), 1)
	assert_eq(_entry_label(0, "NameLabel").text, "Kupfererz")
	assert_eq(_entry_label(0, "AmountLabel").text, "4 / 10")


func test_missing_material_is_shown_in_red() -> void:
	var available: Dictionary[String, int] = {"raw_ore_copper": 9}

	materials.show_materials(_inputs_of("smelt_ingot_copper"), game_content, available)

	assert_eq(_entry_label(0, "AmountLabel").theme_type_variation, &"DangerLabel")


func test_enough_material_is_shown_in_the_normal_color() -> void:
	var available: Dictionary[String, int] = {"raw_ore_copper": 10}

	materials.show_materials(_inputs_of("smelt_ingot_copper"), game_content, available)

	assert_eq(_entry_label(0, "AmountLabel").text, "10 / 10")
	assert_eq(_entry_label(0, "AmountLabel").theme_type_variation, &"")


func test_material_that_is_not_in_the_inventory_counts_as_zero() -> void:
	materials.show_materials(_inputs_of("smelt_ingot_iron"), game_content, {})

	assert_eq(_entry_label(0, "NameLabel").text, "Eisenerz")
	assert_eq(_entry_label(0, "AmountLabel").text, "0 / 10")
	assert_eq(_entry_label(0, "AmountLabel").theme_type_variation, &"DangerLabel")


func test_the_red_goes_away_when_the_material_is_there_later() -> void:
	materials.show_materials(_inputs_of("smelt_ingot_iron"), game_content, {})

	materials.show_materials(_inputs_of("smelt_ingot_iron"), game_content, {"raw_ore_iron": 13})

	assert_eq(_entry_label(0, "AmountLabel").text, "13 / 10")
	assert_eq(_entry_label(0, "AmountLabel").theme_type_variation, &"")


func test_there_is_one_entry_per_input_and_old_ones_are_removed() -> void:
	var two_inputs: Array[RecipeInput] = [
		RecipeInput.create("raw_ore_copper", 2), RecipeInput.create("raw_ore_iron", 3)
	]
	materials.show_materials(two_inputs, game_content, {})
	assert_eq(materials.get_child_count(), 2)

	materials.show_materials(_inputs_of("smelt_ingot_copper"), game_content, {})
	await get_tree().process_frame

	assert_eq(materials.get_child_count(), 1)


func test_an_unknown_item_shows_its_id_and_no_symbol() -> void:
	var unknown_input: Array[RecipeInput] = [RecipeInput.create("no_such_item", 2)]

	materials.show_materials(unknown_input, game_content, {})

	assert_eq(_entry_label(0, "NameLabel").text, "no_such_item")
	var icon := materials.get_child(0).get_node("%Icon") as ItemIcon
	assert_false(icon.visible)


func test_a_known_item_shows_its_symbol_at_the_configured_size() -> void:
	materials.show_materials(_inputs_of("smelt_ingot_copper"), game_content, {})

	var icon := materials.get_child(0).get_node("%Icon") as ItemIcon
	assert_true(icon.visible)
	# RECIPE_ICON_UI.materialSizePx = 24
	assert_eq(icon.custom_minimum_size, Vector2(24, 24))
