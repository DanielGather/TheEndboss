extends GutTest

# Neu (Daniel 23.11.2026): Rezeptkarten und Zusammenfassung zeigen, ob das Stück Sockel trägt und
# damit beim Juwelier geprägt werden kann. Erwartet von Hand aus socket_config.tres: Kopf und Ring
# tragen je nach Qualität 1 bis 2 Sockel (sockets_by_quality 1/1/1/2/2), mit Essenz bis
# max_sockets 4; Stiefel stehen nicht in socket_slots und tragen keinen.
# Seit dem 06.12.2026 gibt es keine Rezepte für Ausrüstung mehr; der Test baut sich das Rezept zum
# Stück selbst (`RecipeChoice` liest vom Rezept nur ID, Level, Barren und XP).

var _content: GameContent
var _ui: RecipePickerUiConfig


func before_all() -> void:
	_content = load("res://src/config/game_content.tres") as GameContent
	_ui = load("res://src/config/recipe_picker_ui_config.tres") as RecipePickerUiConfig


func _choice(output_item_id: String) -> RecipeChoice:
	var recipe := SmithingRecipeDef.new()
	recipe.id = "craft_%s" % output_item_id
	recipe.output_item_id = output_item_id
	recipe.xp_reward = 5
	recipe.inputs = [RecipeInput.create("ingot_copper", 1)]
	return RecipeChoice.from_recipe(recipe, "", [] as Array[String], 99, _content, _ui)


func test_helmet_shows_its_socket_range_and_the_essence_maximum() -> void:
	var choice := _choice("iron_helmet")

	assert_true(choice.has_sockets)
	assert_eq(choice.socket_line, "◆ Prägbar: 1–2 Sockel\n   mit Essenz bis 4")


func test_boots_have_no_sockets() -> void:
	var choice := _choice("copper_boots")

	assert_false(choice.has_sockets)
	assert_eq(choice.socket_line, "Keine Sockel")


func test_ring_shows_its_socket_range() -> void:
	var choice := _choice("copper_ring")

	assert_eq(choice.socket_line, "◆ Prägbar: 1–2 Sockel\n   mit Essenz bis 4")
