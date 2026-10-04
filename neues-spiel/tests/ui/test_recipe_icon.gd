extends GutTest

# Portiert aus RecipeIcon.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): der Rahmen um
# das Symbol eines Rezepts (Liste links, Detail rechts). Darin steckt das Symbol des Ergebnis-Items,
# immer quadratisch (`square`), mit dem Abstand `insetPx` zum Rahmen. Größen und Abstand kommen aus
# der `RecipeUiConfig` (RECIPE_ICON_UI: Liste 36, Detail 84, Abstand 6 px).

const RecipeIconScene = preload("res://src/ui/recipe_icon.tscn")

var game_content: GameContent
var recipe_icon: RecipeIcon


func before_all() -> void:
	game_content = load("res://src/config/game_content.tres") as GameContent


func before_each() -> void:
	recipe_icon = add_child_autofree(RecipeIconScene.instantiate()) as RecipeIcon


func _inner_icon() -> ItemIcon:
	return recipe_icon.get_node("%Icon") as ItemIcon


func test_the_frame_has_the_requested_size() -> void:
	recipe_icon.show_item(game_content.get_item("ingot_copper"), 84)

	assert_eq(recipe_icon.custom_minimum_size, Vector2(84, 84))


func test_the_symbol_is_smaller_by_the_inset_on_both_sides() -> void:
	recipe_icon.show_item(game_content.get_item("ingot_copper"), 84)

	# 84 - 2 * 6 = 72 px: das Dreifache eines 24-px-Bilds (Kommentar in recipeUi.config.ts).
	assert_eq(_inner_icon().custom_minimum_size, Vector2(72, 72))


func test_the_list_size_leaves_room_for_the_symbol() -> void:
	recipe_icon.show_item(game_content.get_item("ingot_copper"), 36)

	assert_eq(_inner_icon().custom_minimum_size, Vector2(24, 24))


func test_it_shows_the_picture_of_the_item() -> void:
	recipe_icon.show_item(game_content.get_item("ingot_copper"), 84)

	var picture := _inner_icon().get_node("%Picture") as TextureRect
	assert_true(picture.visible)
	assert_eq(picture.texture.resource_path, "res://assets/items/copper_ingot.png")


func test_a_resource_without_a_picture_gets_a_square_placeholder() -> void:
	# `square` in der Referenz: Auch ein Rohstoff ist im Rahmen quadratisch, nicht rund.
	recipe_icon.show_item(game_content.get_item("ingot_mithril"), 84)

	var placeholder := _inner_icon().get_node("%Placeholder") as Panel
	var style := placeholder.get_theme_stylebox("panel") as StyleBoxFlat
	assert_eq(style.corner_radius_top_left, _inner_icon().config.square_corner_radius_px)


func test_the_inset_comes_from_the_config() -> void:
	var small_inset := RecipeUiConfig.new()
	small_inset.icon_inset_px = 2
	recipe_icon.ui_config = small_inset

	recipe_icon.show_item(game_content.get_item("ingot_copper"), 84)

	assert_eq(_inner_icon().custom_minimum_size, Vector2(80, 80))


func test_the_frame_does_not_swallow_mouse_clicks() -> void:
	assert_eq(recipe_icon.mouse_filter, Control.MOUSE_FILTER_IGNORE)
