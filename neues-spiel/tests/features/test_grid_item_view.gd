extends GridItemViewTestCase

# Portiert aus `GridItem` in GridBoard.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür):
# Ein Item im Raster belegt seine Zellen (gedreht), zeigt sein Symbol in der obersten linken Zelle
# und, ab Stufe 1, die Marke "+N". Es färbt sich beim Überfahren (Hover) und, wenn es per
# Rechtsklick gewählt ist; beim Ziehen bleibt es blass an seinem Platz. Hier mit Godots Bordmitteln:
# `_has_point` für die Zellen, `_get_drag_data` für den Start des Ziehens, `_gui_input` für den
# Rechtsklick (Action `select_item`, Beschluss 39), `_input` für das Drehen (Action `rotate_item`,
# Beschluss 38) und `_make_custom_tooltip` für den Infokasten. Alle Farben und Maße kommen aus
# `InventoryGridUiConfig` (Beschluss 40). Der Baustein kennt den `GameState` nicht: Das Raster gibt
# ihm Eintrag, Item, Werte und Stufe.
#
# Ohne Maus getestet: Die virtuellen Funktionen werden direkt aufgerufen, Mausereignisse als
# `InputEvent` gebaut, und `NOTIFICATION_DRAG_BEGIN`/`_END` (die Godot an alle Knoten schickt) von
# Hand ausgelöst.
#
# Erwartete Werte (aus der Config, von Hand): Zellgröße 44 px. iron_hat (Kupferhut) 2 x 2 Zellen,
# iron_shoulders ("XXX") 3 x 1, copper_boots (["X.", "XX"]) L-Form mit den Zellen (0,0), (0,1),
# (1,1). Gedreht um eine Vierteldrehung wird aus 3 x 1 ein 1 x 3.

# Aufbau: `GridItemViewTestCase` (Hilfen), die Tests sind nach Thema auf drei Dateien verteilt
# (Zellen und Marke, Zustand und Wahl, Ziehen/Drehen/Tooltip).


func test_the_view_is_as_large_as_the_cells_of_its_shape() -> void:
	assert_eq(build_view("iron_hat").size, Vector2(2 * CELL, 2 * CELL))
	assert_eq(build_view("iron_shoulders").size, Vector2(3 * CELL, 1 * CELL))


func test_a_rotated_item_swaps_width_and_height() -> void:
	assert_eq(build_view("iron_shoulders", 1).size, Vector2(1 * CELL, 3 * CELL))
	assert_eq(build_view("iron_shoulders", 2).size, Vector2(3 * CELL, 1 * CELL))
	assert_eq(build_view("iron_shoulders", 3).size, Vector2(1 * CELL, 3 * CELL))


func test_the_view_reacts_only_to_the_cells_of_its_shape() -> void:
	# L-Form ["X.", "XX"]: Zellen (0,0), (0,1), (1,1); die Zelle (1,0) oben rechts ist leer.
	var view := build_view("copper_boots")

	assert_true(view._has_point(Vector2(10, 10)), "Zelle (0,0)")
	assert_true(view._has_point(Vector2(10, 60)), "Zelle (0,1)")
	assert_true(view._has_point(Vector2(60, 60)), "Zelle (1,1)")
	assert_false(view._has_point(Vector2(60, 10)), "Zelle (1,0) ist leer")


func test_a_point_outside_the_view_hits_nothing() -> void:
	var view := build_view("iron_hat")

	assert_false(view._has_point(Vector2(-1, 10)))
	assert_false(view._has_point(Vector2(10, -1)))
	assert_false(view._has_point(Vector2(2 * CELL, 10)), "der rechte Rand gehört nicht mehr dazu")
	assert_false(view._has_point(Vector2(10, 2 * CELL)))


func test_the_cells_turn_with_the_item() -> void:
	# ["X.", "XX"] einmal im Uhrzeigersinn gedreht: Zellen (0,0), (1,0), (0,1) (die Lücke wandert
	# nach unten rechts).
	var view := build_view("copper_boots", 1)

	assert_true(view._has_point(Vector2(10, 10)), "Zelle (0,0)")
	assert_true(view._has_point(Vector2(60, 10)), "Zelle (1,0)")
	assert_true(view._has_point(Vector2(10, 60)), "Zelle (0,1)")
	assert_false(view._has_point(Vector2(60, 60)), "Zelle (1,1) ist leer")


func test_the_view_keeps_the_ids_of_the_entry() -> void:
	var view := build_view("iron_hat", 0, 0, GridLayouts.GridName.ACTIVE)

	assert_eq(view.instance_id, "inst-1")
	assert_eq(view.grid_name, GridLayouts.GridName.ACTIVE)


# PRD Inventar-Look 2.1: Das Item ist EIN Block. Rand und Rundung gibt es nur an den Außenkanten
# der Form, innen gehen die Zellen nahtlos ineinander über. Erwartete Werte von Hand: iron_hat
# (2 x 2): die Zelle (0,0) hat Außenkanten links und oben, (1,1) rechts und unten.
# copper_boots (L-Form (0,0), (0,1), (1,1)): die Zelle (0,1) hat links und unten Außenkanten und
# keine rechts (dort liegt (1,1)).


func test_the_outer_sides_of_a_block_are_only_its_outline() -> void:
	var view := build_view("iron_hat")

	assert_eq(view._get_outer_sides(Vector2i(0, 0)), Vector4i(1, 1, 0, 0))
	assert_eq(view._get_outer_sides(Vector2i(1, 0)), Vector4i(0, 1, 1, 0))
	assert_eq(view._get_outer_sides(Vector2i(0, 1)), Vector4i(1, 0, 0, 1))
	assert_eq(view._get_outer_sides(Vector2i(1, 1)), Vector4i(0, 0, 1, 1))


func test_an_l_shape_has_no_outer_side_where_its_cells_touch() -> void:
	var view := build_view("copper_boots")

	assert_eq(view._get_outer_sides(Vector2i(0, 0)), Vector4i(1, 1, 1, 0))
	assert_eq(view._get_outer_sides(Vector2i(0, 1)), Vector4i(1, 0, 0, 1))


func test_the_style_rounds_only_outer_corners_and_borders_only_outer_sides() -> void:
	var view := build_view("iron_hat")
	var top_left := view._get_style(Vector4i(1, 1, 0, 0), false)
	var inner := view._get_style(Vector4i(0, 0, 0, 0), false)

	assert_eq(top_left.corner_radius_top_left, config.item_corner_radius_px)
	assert_eq(top_left.corner_radius_top_right, 0)
	assert_eq(top_left.border_width_left, config.tile_border_width_px)
	assert_eq(top_left.border_width_right, 0)
	assert_eq(inner.corner_radius_top_left, 0)
	assert_eq(inner.border_width_top, 0)


func test_the_styles_are_built_once_and_reused() -> void:
	var view := build_view("iron_hat")

	assert_same(
		view._get_style(Vector4i(1, 1, 0, 0), false), view._get_style(Vector4i(1, 1, 0, 0), false)
	)


func test_the_gap_is_on_outer_sides_and_inner_sides_overlap() -> void:
	var view := build_view("iron_hat")
	var gap := float(config.item_gap_px)
	var overlap := float(config.item_seam_overlap_px)

	var rect := view._get_cell_rect(Vector2i(0, 0), CELL, Vector4i(1, 1, 0, 0))

	assert_eq(rect, Rect2(gap, gap, CELL - gap + overlap, CELL - gap + overlap))


func test_an_item_without_upgrade_has_no_badge() -> void:
	var view := build_view("iron_hat")

	assert_false((view.get_node("%UpgradeBadge") as Label).visible)


func test_an_upgraded_item_shows_its_level_as_a_badge() -> void:
	var view := build_view("iron_hat", 0, 2)

	var badge := view.get_node("%UpgradeBadge") as Label
	assert_true(badge.visible)
	assert_eq(badge.text, "+2")


func test_the_badge_has_the_color_and_size_of_the_config() -> void:
	var view := build_view("iron_hat", 0, 1)

	var badge := view.get_node("%UpgradeBadge") as Label
	assert_eq(badge.get_theme_color(&"font_color"), config.upgrade_badge_color)
	assert_eq(badge.get_theme_font_size(&"font_size"), config.upgrade_badge_font_size_px)


func test_the_icon_has_the_cell_icon_size_of_the_config() -> void:
	var view := build_view("iron_hat")

	var icon := view.get_node("%Icon") as ItemIcon
	assert_eq(icon.size, Vector2(config.cell_icon_size_px, config.cell_icon_size_px))


func test_the_icon_shows_the_picture_or_the_color_of_the_item() -> void:
	# Das Symbol zeigt das Item (`icon_ref` mit der Farbe der `ItemIconConfig`), nicht den Ersatz:
	# Das Raster kennt das Aussehen nicht, es gibt dem Symbol nur das Item. Ein Rahmen hat kein
	# Formbild (Ausrüstung zeigt seit PRD Stäbe/Runen/Passivbaum 8 ihr Bild über die ganze Form).
	var view := build_view("copper_setting_frame")

	var icon := view.get_node("%Icon") as ItemIcon
	var placeholder_style := (
		(icon.get_node("%Placeholder") as Panel).get_theme_stylebox(&"panel") as StyleBoxFlat
	)
	assert_eq(
		placeholder_style.bg_color, icon.config.get_placeholder_color("equip-frame"), "Platzhalter"
	)
	assert_ne(placeholder_style.bg_color, icon.config.fallback_color, "nicht die Ersatzfarbe")


func test_the_icon_sits_in_the_upper_left_cell_of_the_shape() -> void:
	# Die oberste Zeile, darin die linkeste Zelle. Bei der L-Form ["X.", "XX"] ist es (0,0); gedreht
	# (Zellen (0,0), (1,0), (0,1)) bleibt es (0,0). Das Symbol liegt in der Mitte dieser Zelle.
	var view := build_view("copper_boots")

	var icon := view.get_node("%Icon") as Control
	var cell_center := Vector2(CELL, CELL) / 2.0
	assert_eq(icon.position + icon.size / 2.0, cell_center)


func test_the_icon_sits_in_the_top_row_even_when_a_cell_further_left_lies_lower() -> void:
	# Die L-Form ["X.", "XX"] dreimal gedreht ist [".X", "XX"]: Die oberste Zeile hat nur die Zelle
	# (1,0), die linkeste Zelle (0,1) liegt tiefer. Das Symbol liegt oben, in (1,0).
	var view := build_view("copper_boots", 3)

	var icon := view.get_node("%Icon") as Control
	assert_eq(icon.position + icon.size / 2.0, Vector2(1.5 * CELL, 0.5 * CELL))


func test_the_icon_of_an_item_whose_top_row_starts_right_sits_in_that_cell() -> void:
	# Aus ["XXX"] einmal gedreht wird eine Spalte (1 x 3); das Symbol liegt oben.
	var view := build_view("iron_shoulders", 1)

	var icon := view.get_node("%Icon") as Control
	assert_eq(icon.position + icon.size / 2.0, Vector2(CELL, CELL) / 2.0)


func test_the_badge_sits_in_the_lower_right_corner_of_the_icon_cell() -> void:
	# index.css: right 2px, bottom 1px (hier der Abstand `upgrade_badge_inset_px` für beide).
	var view := build_view("iron_hat", 0, 1)

	var badge := view.get_node("%UpgradeBadge") as Control
	var inset := float(config.upgrade_badge_inset_px)
	assert_eq(badge.position + badge.size, Vector2(CELL - inset, CELL - inset))
