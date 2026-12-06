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
# Erwartete Werte (aus der Config, von Hand): Zellgröße 44 px. gear_head (Helm) 2 x 2 Zellen,
# gear_shoulders ("XXX") 3 x 1, gear_feet (["X.", "XX"]) L-Form mit den Zellen (0,0), (0,1),
# (1,1). Gedreht um eine Vierteldrehung wird aus 3 x 1 ein 1 x 3.

# Aufbau: `GridItemViewTestCase` (Hilfen), die Tests sind nach Thema auf drei Dateien verteilt
# (Zellen und Marke, Zustand und Wahl, Ziehen/Drehen/Tooltip).


func test_a_resting_item_has_the_tile_colors() -> void:
	var view := build_view("gear_head")

	assert_eq(view.get_tile_background(), config.tile_background)
	assert_eq(view.get_tile_border_color(), config.tile_border_color)


func test_the_hovered_item_has_the_hover_colors() -> void:
	var view := build_view("gear_head")

	view.mouse_entered.emit()

	assert_true(view.is_hovered())
	assert_eq(view.get_tile_background(), config.hover_background)
	assert_eq(view.get_tile_border_color(), config.hover_border_color)


func test_leaving_the_item_takes_the_hover_away() -> void:
	var view := build_view("gear_head")
	view.mouse_entered.emit()

	view.mouse_exited.emit()

	assert_false(view.is_hovered())
	assert_eq(view.get_tile_background(), config.tile_background)


func test_the_selected_item_has_the_selected_border() -> void:
	var view := build_view("gear_head")

	view.set_selected(true)

	assert_true(view.is_selected())
	assert_eq(view.get_tile_border_color(), config.selected_border_color)
	assert_eq(view.get_tile_background(), config.tile_background, "der Hintergrund bleibt")


func test_the_selected_border_wins_over_the_hover_border() -> void:
	var view := build_view("gear_head")
	view.set_selected(true)

	view.mouse_entered.emit()

	assert_eq(view.get_tile_border_color(), config.selected_border_color)
	assert_eq(view.get_tile_background(), config.hover_background)


func test_deselecting_restores_the_border() -> void:
	var view := build_view("gear_head")
	view.set_selected(true)

	view.set_selected(false)

	assert_false(view.is_selected())
	assert_eq(view.get_tile_border_color(), config.tile_border_color)


func test_during_a_drag_no_item_is_hovered() -> void:
	# Beim Ziehen zeigt das Symbol am Zeiger das Item, Hervorhebung und Infokasten stören nur.
	var view := build_view("gear_head")
	view.notification(Node.NOTIFICATION_DRAG_BEGIN)

	view.mouse_entered.emit()

	assert_false(view.is_hovered())
	assert_eq(view.get_tile_background(), config.tile_background)


func test_a_hover_from_before_the_drag_ends_with_the_drag_start() -> void:
	var view := build_view("gear_head")
	view.mouse_entered.emit()

	view.notification(Node.NOTIFICATION_DRAG_BEGIN)

	assert_false(view.is_hovered())


func test_a_right_click_selects_the_item() -> void:
	var view := build_view("gear_head")
	watch_signals(view)

	view._gui_input(right_click())

	assert_signal_emit_count(view, "selected", 1)
	assert_signal_emitted_with_parameters(view, "selected", ["inst-1"])


func test_a_left_click_does_not_select() -> void:
	var view := build_view("gear_head")
	watch_signals(view)

	view._gui_input(left_click())

	assert_signal_not_emitted(view, "selected")


func test_releasing_the_right_button_does_not_select_again() -> void:
	var view := build_view("gear_head")
	watch_signals(view)
	var release := right_click()
	release.pressed = false

	view._gui_input(release)

	assert_signal_not_emitted(view, "selected")
