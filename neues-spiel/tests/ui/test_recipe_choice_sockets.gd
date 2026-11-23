extends GutTest

# Neu (Daniel 23.11.2026): Rezeptkarten und Zusammenfassung zeigen, ob das Stück Sockel trägt und
# damit beim Juwelier geprägt werden kann. Erwartet von Hand aus socket_config.tres: Kopf und Ring
# tragen je nach Qualität 1 bis 2 Sockel (sockets_by_quality 1/1/1/2/2), mit Essenz bis
# max_sockets 4; Stiefel stehen nicht in socket_slots und tragen keinen.

var _content: GameContent
var _ui: RecipePickerUiConfig


func before_all() -> void:
	_content = load("res://src/config/game_content.tres") as GameContent
	_ui = load("res://src/config/recipe_picker_ui_config.tres") as RecipePickerUiConfig


func _choice(recipe_id: String) -> RecipeChoice:
	return RecipeChoice.from_recipe(
		_content.get_smithing_recipe(recipe_id), "", [] as Array[String], 99, _content, _ui
	)


func test_helmet_shows_its_socket_range_and_the_essence_maximum() -> void:
	var choice := _choice("craft_iron_helmet")

	assert_true(choice.has_sockets)
	assert_eq(choice.socket_line, "◆ Prägbar: 1–2 Sockel\n   mit Essenz bis 4")


func test_boots_have_no_sockets() -> void:
	var choice := _choice("craft_copper_boots")

	assert_false(choice.has_sockets)
	assert_eq(choice.socket_line, "Keine Sockel")


func test_jeweler_ring_shows_its_socket_range() -> void:
	var recipe: JewelcraftingRecipeDef = null
	for jewel_recipe in _content.jewelcrafting_recipes:
		if jewel_recipe.output_item_id == "copper_ring":
			recipe = jewel_recipe
	var choice := RecipeChoice.from_recipe(recipe, "", [] as Array[String], 99, _content, _ui)

	assert_eq(choice.socket_line, "◆ Prägbar: 1–2 Sockel\n   mit Essenz bis 4")
