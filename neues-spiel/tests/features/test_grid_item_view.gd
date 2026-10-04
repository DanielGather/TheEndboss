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


func test_the_border_lies_inside_the_cell() -> void:
	# index.css: border 1px solid mit border-box: Der Strich liegt innerhalb der Zelle. Ein Strich der
	# Breite 1 ist um 0,5 nach innen verschoben, damit er genau eine Pixelreihe füllt.
	var cell_rect := Rect2(88.0, 44.0, 44.0, 44.0)

	var border_rect := GridItemView.get_border_rect(cell_rect, 1)

	assert_eq(border_rect, Rect2(88.5, 44.5, 43.0, 43.0))


func test_a_wider_border_moves_further_inside() -> void:
	var border_rect := GridItemView.get_border_rect(Rect2(0.0, 0.0, 44.0, 44.0), 3)

	assert_eq(border_rect, Rect2(1.5, 1.5, 41.0, 41.0))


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
	# Das Symbol zeigt das Item (`icon_ref` "equip-head" mit der Farbe der `ItemIconConfig`), nicht den
	# Ersatz: Das Raster kennt das Aussehen nicht, es gibt dem Symbol nur das Item.
	var view := build_view("iron_hat")

	var icon := view.get_node("%Icon") as ItemIcon
	var placeholder_style := (
		(icon.get_node("%Placeholder") as Panel).get_theme_stylebox(&"panel") as StyleBoxFlat
	)
	assert_eq(
		placeholder_style.bg_color, icon.config.get_placeholder_color("equip-head"), "Platzhalter"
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
