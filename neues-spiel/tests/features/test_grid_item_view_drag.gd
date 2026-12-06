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


func test_dragging_starts_with_the_data_of_the_item() -> void:
	var view := build_view("gear_shoulders", 1, 0, GridLayouts.GridName.ACTIVE)

	var drag_data := view._get_drag_data(Vector2(10, 10)) as GridDragData

	assert_not_null(drag_data, "ein GridDragData")
	if drag_data == null:
		return
	assert_eq(drag_data.instance_id, "inst-1")
	assert_eq(drag_data.item_id, "gear_shoulders")
	assert_eq(drag_data.source_grid, GridLayouts.GridName.ACTIVE)
	assert_eq(drag_data.rotation_quarter_turns, 1, "die Drehung des Items im Raster")


func test_dragging_remembers_the_storage_as_the_source() -> void:
	var view := build_view("gear_head", 0, 0, GridLayouts.GridName.STORAGE)

	var drag_data := view._get_drag_data(Vector2(10, 10)) as GridDragData

	assert_eq(drag_data.source_grid, GridLayouts.GridName.STORAGE)


func test_the_dragged_item_stays_pale_at_its_old_place() -> void:
	var view := build_view("gear_head")

	view._get_drag_data(Vector2(10, 10))

	assert_true(view.is_being_dragged())
	assert_almost_eq(view.modulate.a, config.dragged_opacity, 0.0001)


func test_the_end_of_the_drag_restores_the_item() -> void:
	var view := build_view("gear_head")
	view._get_drag_data(Vector2(10, 10))
	view.notification(Node.NOTIFICATION_DRAG_BEGIN)

	view.notification(Node.NOTIFICATION_DRAG_END)

	assert_false(view.is_being_dragged())
	assert_eq(view.modulate.a, 1.0)
	view.mouse_entered.emit()
	assert_true(view.is_hovered(), "nach dem Ziehen färbt der Hover wieder")


func test_an_item_that_is_not_dragged_stays_opaque() -> void:
	assert_eq(build_view("gear_head").modulate.a, 1.0)


func test_a_drag_start_does_not_change_the_game() -> void:
	# Der Baustein kennt den GameState nicht: Ziehen ändert nur ihn selbst.
	var view := build_view("gear_head")

	view._get_drag_data(Vector2(10, 10))

	assert_false(view.is_selected())


func test_r_rotates_the_dragged_item() -> void:
	var view := build_view("gear_shoulders")
	var drag_data := view._get_drag_data(Vector2.ZERO) as GridDragData

	view._input(key_event(KEY_R))

	assert_eq(drag_data.rotation_quarter_turns, 1)


func test_f_mirrors_the_dragged_item() -> void:
	var view := build_view("gear_shoulders")
	var drag_data := view._get_drag_data(Vector2.ZERO) as GridDragData

	view._input(key_event(KEY_F))

	assert_true(drag_data.is_mirrored)
	assert_eq(drag_data.rotation_quarter_turns, 0)


func test_f_does_nothing_when_mirroring_is_not_allowed() -> void:
	var view := build_view("gear_shoulders")
	view.is_mirror_allowed = false
	var drag_data := view._get_drag_data(Vector2.ZERO) as GridDragData

	view._input(key_event(KEY_F))

	assert_false(drag_data.is_mirrored)


func test_f_without_a_drag_mirrors_nothing() -> void:
	var view := build_view("gear_shoulders")

	view._input(key_event(KEY_F))

	assert_false(view.is_being_dragged())


func test_each_press_of_r_turns_another_quarter() -> void:
	var view := build_view("gear_shoulders")
	var drag_data := view._get_drag_data(Vector2.ZERO) as GridDragData

	view._input(key_event(KEY_R))
	view._input(key_event(KEY_R))
	view._input(key_event(KEY_R))
	view._input(key_event(KEY_R))

	assert_eq(drag_data.rotation_quarter_turns, 0, "vier Vierteldrehungen sind eine ganze")


func test_a_held_r_does_not_keep_turning() -> void:
	# Das Wiederholen einer gehaltenen Taste (echo) zählt nicht.
	var view := build_view("gear_shoulders")
	var drag_data := view._get_drag_data(Vector2.ZERO) as GridDragData

	view._input(key_event(KEY_R, true))

	assert_eq(drag_data.rotation_quarter_turns, 0)


func test_other_keys_do_not_rotate() -> void:
	var view := build_view("gear_shoulders")
	var drag_data := view._get_drag_data(Vector2.ZERO) as GridDragData

	view._input(key_event(KEY_E))
	view._input(key_event(KEY_SPACE))

	assert_eq(drag_data.rotation_quarter_turns, 0)


func test_r_without_a_drag_rotates_nothing() -> void:
	# Ohne Ziehen gibt es nichts zu drehen: Tap-zum-Drehen ist gestrichen (Beschluss 11).
	var view := build_view("gear_shoulders")
	watch_signals(view)

	view._input(key_event(KEY_R))

	assert_false(view.is_being_dragged())
	assert_eq(view.size, Vector2(3 * CELL, 1 * CELL), "das Item im Raster bleibt, wie es ist")


func test_after_the_drag_r_rotates_nothing_any_more() -> void:
	var view := build_view("gear_shoulders")
	var drag_data := view._get_drag_data(Vector2.ZERO) as GridDragData
	view.notification(Node.NOTIFICATION_DRAG_END)

	view._input(key_event(KEY_R))

	assert_eq(drag_data.rotation_quarter_turns, 0)


func test_the_view_listens_for_keys_only_while_it_is_dragged() -> void:
	var view := build_view("gear_shoulders")
	assert_false(view.is_processing_input(), "im Ruhezustand hört das Item nicht auf Tasten")

	view._get_drag_data(Vector2.ZERO)
	assert_true(view.is_processing_input())

	view.notification(Node.NOTIFICATION_DRAG_END)
	assert_false(view.is_processing_input())


func test_the_item_has_a_tooltip_text() -> void:
	# Godot zeigt einen Tooltip nur bei nicht leerem Text; `_make_custom_tooltip` ersetzt den Inhalt.
	var view := build_view("gear_head")

	assert_eq(view.tooltip_text, "Helm")


func test_the_custom_tooltip_shows_name_and_values_with_the_upgrade_bonus() -> void:
	# Warlock-Helm mit `SaveFixture.hat_values` (9 Leben) auf Stufe 1 (+5 %): 9 * 1,05 = 9,45 Leben.
	var view := build_view(
		"warlock_helm", 0, 1, GridLayouts.GridName.STORAGE, SaveFixture.hat_values()
	)

	var tooltip := view._make_custom_tooltip("Warlock-Helm") as ItemTooltip
	add_child_autofree(tooltip)

	assert_not_null(tooltip, "ein ItemTooltip")
	assert_eq((tooltip.get_node("%NameLabel") as Label).text, "Warlock-Helm")
	assert_eq((tooltip.get_node("%UpgradeLabel") as Label).text, "+1")
	var first_stat := tooltip.get_node("%StatList").get_child(0) as Label
	assert_eq(first_stat.text, "+9,45 Leben")


func test_the_custom_tooltip_of_an_item_without_upgrade_has_the_plain_values() -> void:
	# Helm mit `SaveFixture.hat_values`: Grundwert Leben T6 mit Wurf 0 = 6 * 1,5 = 9 Leben.
	var view := build_view(
		"gear_head", 0, 0, GridLayouts.GridName.STORAGE, SaveFixture.hat_values()
	)

	var tooltip := view._make_custom_tooltip("") as ItemTooltip
	add_child_autofree(tooltip)

	assert_false((tooltip.get_node("%UpgradeLabel") as Label).visible)
	assert_eq((tooltip.get_node("%StatList").get_child(0) as Label).text, "+9 Leben")


func test_each_tooltip_is_a_new_node() -> void:
	# Godot gibt den Inhalt nach dem Anzeigen frei: Ein zweiter Aufruf braucht einen neuen Knoten.
	var view := build_view("gear_head")

	var first_tooltip := view._make_custom_tooltip("") as Node
	var second_tooltip := view._make_custom_tooltip("") as Node
	add_child_autofree(first_tooltip)
	add_child_autofree(second_tooltip)

	assert_ne(first_tooltip, second_tooltip)
