extends GutTest

# Portiert aus ItemIcon.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): Ein Item mit
# Bild (`ICON_IMAGE_FILES`) zeigt das Bild, jedes andere einen farbigen Platzhalter (Rohstoffe als
# Kreis, Ausrüstung als abgerundetes Quadrat, oder erzwungen quadratisch), ein Item ohne Eintrag die
# Ersatzfarbe. Farben, Bilder und Rahmen kommen aus der `ItemIconConfig` (Regel 8), nicht aus dem
# Code. Die erwarteten Farben sind die der Referenz (`COLOR_BY_ICON_REF`), nicht aus dem eigenen
# Code abgeleitet.

const ItemIconScene = preload("res://src/ui/item_icon.tscn")

var game_content: GameContent
var icon: ItemIcon


func before_all() -> void:
	game_content = load("res://src/config/game_content.tres") as GameContent


func before_each() -> void:
	icon = add_child_autofree(ItemIconScene.instantiate()) as ItemIcon


func _picture() -> TextureRect:
	return icon.get_node("%Picture") as TextureRect


func _placeholder() -> Panel:
	return icon.get_node("%Placeholder") as Panel


func _placeholder_style() -> StyleBoxFlat:
	return _placeholder().get_theme_stylebox("panel") as StyleBoxFlat


func _item(item_id: String) -> ItemDef:
	return game_content.get_item(item_id)


func _build_config(placeholder_color: Color) -> ItemIconConfig:
	var icon_def := ItemIconDef.new()
	icon_def.icon_ref = "ore-copper"
	icon_def.placeholder_color = placeholder_color
	var config := ItemIconConfig.new()
	config.icons = [icon_def] as Array[ItemIconDef]
	config.fallback_color = Color.MAGENTA
	config.border_color = Color.WHITE
	config.border_width_px = 3
	config.square_corner_radius_px = 9
	return config


func test_an_item_with_a_picture_shows_the_picture_and_no_placeholder() -> void:
	icon.show_item(_item("raw_ore_copper"))

	assert_true(_picture().visible)
	assert_false(_placeholder().visible)
	assert_not_null(_picture().texture)
	assert_eq(_picture().texture.resource_path, "res://assets/items/copper_ore.png")


func test_an_item_without_a_picture_shows_a_colored_placeholder() -> void:
	icon.show_item(_item("raw_ore_mithril"))

	assert_false(_picture().visible)
	assert_true(_placeholder().visible)
	# ore-mithril in COLOR_BY_ICON_REF: "#6fb8c9".
	assert_true(_placeholder_style().bg_color.is_equal_approx(Color("#6fb8c9")))


func test_equipment_shows_its_own_picture_fitted_into_the_square() -> void:
	# Seit PRD Stäbe/Runen/Passivbaum 8: jedes Ausrüstungsteil hat ein Formbild. Im quadratischen
	# Symbol wird es mit festem Seitenverhältnis eingepasst und weich gezeichnet.
	icon.show_item(_item("copper_legs"))

	assert_true(_picture().visible)
	assert_false(_placeholder().visible)
	assert_eq(_picture().texture.resource_path, "res://assets/items/equipment/copper_legs.png")
	assert_eq(_picture().stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	assert_eq(_picture().texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR)


func test_pixel_art_stays_sharp() -> void:
	icon.show_item(_item("raw_ore_copper"))

	assert_eq(_picture().texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)


func test_a_resource_placeholder_is_round() -> void:
	icon.set_icon_size(40)
	icon.show_item(_item("raw_ore_mithril"))

	# Ein Kreis: Der Radius ist mindestens die halbe Kantenlänge (Godot kürzt ihn darauf).
	assert_gte(_placeholder_style().corner_radius_top_left, 20)


func test_an_equipment_placeholder_is_a_rounded_square() -> void:
	icon.config = _build_config(Color.RED)
	icon.show_item(_item("iron_hat"))

	assert_eq(_placeholder_style().corner_radius_top_left, 9)


func test_a_resource_can_be_forced_square() -> void:
	icon.config = _build_config(Color.RED)
	icon.show_item(_item("raw_ore_mithril"), true)

	assert_eq(_placeholder_style().corner_radius_top_left, 9)


func test_the_border_comes_from_the_config() -> void:
	icon.config = _build_config(Color.RED)
	icon.show_item(_item("raw_ore_mithril"))

	assert_eq(_placeholder_style().border_color, Color.WHITE)
	assert_eq(_placeholder_style().border_width_left, 3)


func test_an_item_without_an_entry_gets_the_fallback_color() -> void:
	icon.config = _build_config(Color.RED)
	icon.show_item(_item("iron_hat"))

	assert_eq(_placeholder_style().bg_color, Color.MAGENTA)


func test_the_color_of_an_entry_comes_from_the_config() -> void:
	icon.config = _build_config(Color.RED)
	icon.show_item(_item("raw_ore_copper"))

	assert_false(_picture().visible, "dieser Eintrag hat kein Bild")
	assert_eq(_placeholder_style().bg_color, Color.RED)


func test_showing_another_item_replaces_the_picture_with_the_placeholder() -> void:
	icon.show_item(_item("raw_ore_copper"))
	icon.show_item(_item("raw_ore_mithril"))

	assert_false(_picture().visible)
	assert_true(_placeholder().visible)


func test_the_size_is_the_minimum_size_of_the_icon() -> void:
	icon.set_icon_size(48)

	assert_eq(icon.custom_minimum_size, Vector2(48, 48))


func test_the_picture_is_drawn_sharp_like_pixel_art() -> void:
	assert_eq(_picture().texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)


func test_the_icon_does_not_swallow_mouse_clicks() -> void:
	# Ein Rezept-Eintrag (Knopf) enthält Symbole; ein Klick darauf muss beim Knopf ankommen.
	assert_eq(icon.mouse_filter, Control.MOUSE_FILTER_IGNORE)
