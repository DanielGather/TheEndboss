extends DamageMeterPanelTestCase

# Neu (PRD Damage-Meter A5, E10, E11, Etappe 5): Das Live-Meter ist erst gebunden zu sehen, beim
# ersten Start oben rechts unter den Leisten des HUD. Die Taste T (`toggle_damage_meter`), der
# Schließen-Knopf und das Kontextmenü der Kopfzeile blenden es aus und ein; Ziehen an der Kopfzeile
# verschiebt es, immer ganz im Bild, auch nach einer Größenänderung. Sichtbarkeit und Lage (0–1)
# landen im `InterfaceService` (gespeichert in den Einstellungen). Ein Klick, der auf dem Meter
# beginnt, gehört dem Meter (`is_holding_pointer`): Der Boss-Kampf feuert dann nicht.


func _toggle_event() -> InputEventAction:
	var toggle := InputEventAction.new()
	toggle.action = &"toggle_damage_meter"
	toggle.pressed = true
	return toggle


func _mouse_button(
	at: Vector2, is_pressed: bool, button_index: MouseButton = MOUSE_BUTTON_LEFT
) -> InputEventMouseButton:
	var button := InputEventMouseButton.new()
	button.button_index = button_index
	button.pressed = is_pressed
	button.position = at
	return button


func _motion(at: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	return motion


func _stored() -> DamageMeterSettings:
	return InterfaceService.get_damage_meter_settings(
		load("res://src/config/damage_meter/damage_meter_config.tres") as DamageMeterConfig
	)


func test_an_unbound_meter_is_hidden() -> void:
	var panel := build_panel()

	assert_false(panel.visible)


func test_a_bound_meter_is_visible_at_first_start_and_hidden_without_a_tally() -> void:
	var panel := build_bound_panel(new_tally())
	assert_true(panel.visible, "E11")

	panel.bind(null, func() -> float: return run_ms)
	assert_false(panel.visible)


func test_the_action_hides_and_shows_the_meter_and_remembers_it() -> void:
	var panel := build_bound_panel(new_tally())

	panel._unhandled_input(_toggle_event())
	assert_false(panel.visible)
	assert_false(_stored().is_shown)

	panel._unhandled_input(_toggle_event())
	assert_true(panel.visible)
	assert_true(_stored().is_shown)


func test_the_close_button_hides_the_meter_and_names_the_key() -> void:
	var panel := build_bound_panel(new_tally())

	assert_string_contains(panel.get_close_button().tooltip_text, "(T)")
	assert_eq(panel.get_close_button().focus_mode, Control.FOCUS_NONE, "Leertaste ist Blink")
	panel.get_close_button().pressed.emit()

	assert_false(panel.visible)
	assert_false(_stored().is_shown)


func test_the_context_menu_resets_the_position_and_hides() -> void:
	var panel := build_bound_panel(new_tally())
	InterfaceService.apply_damage_meter_settings(_stored().with_anchor(Vector2(0.2, 0.8)))
	var menu := panel.get_context_menu()
	assert_eq(menu.get_item_text(0), "Position zurücksetzen")
	assert_eq(menu.get_item_text(1), "Ausblenden")

	menu.id_pressed.emit(menu.get_item_id(0))
	assert_eq(_stored().anchor, Vector2(1.0, 0.0))

	menu.id_pressed.emit(menu.get_item_id(1))
	assert_false(panel.visible)


func test_at_first_start_it_stands_top_right_below_the_hud_bars() -> void:
	var panel := build_bound_panel(new_tally())
	await wait_for_layout()
	var config := panel.config

	assert_almost_eq(panel.position.x + panel.size.x, VIEW_SIZE.x - config.screen_margin_px, 0.5)
	assert_almost_eq(panel.position.y, config.screen_margin_px + config.top_reserved_px, 0.5)


func test_a_stored_anchor_places_the_meter_in_the_free_space() -> void:
	var panel := build_bound_panel(new_tally())
	InterfaceService.apply_damage_meter_settings(_stored().with_anchor(Vector2(0.0, 1.0)))
	await wait_for_layout()
	var config := panel.config

	assert_almost_eq(panel.position.x, config.screen_margin_px, 0.5)
	assert_almost_eq(panel.position.y + panel.size.y, VIEW_SIZE.y - config.screen_margin_px, 0.5)


func test_after_a_smaller_window_it_stays_fully_inside() -> void:
	var panel := build_bound_panel(new_tally())
	await wait_for_layout()

	viewport.size = Vector2i(900, 600)
	await wait_for_layout()

	var view := Rect2(Vector2.ZERO, Vector2(900.0, 600.0))
	assert_true(view.encloses(panel.get_rect()), "%s in %s" % [panel.get_rect(), view])
	assert_almost_eq(panel.position.x + panel.size.x, 900.0 - panel.config.screen_margin_px, 0.5)


func test_dragging_the_header_moves_the_meter_and_stores_the_position_on_release() -> void:
	var panel := build_bound_panel(new_tally())
	await wait_for_layout()
	var start := panel.position
	var header := panel.get_header()

	header.gui_input.emit(_mouse_button(Vector2(20.0, 10.0), true))
	header.gui_input.emit(_motion(Vector2(20.0 - 600.0, 10.0 + 300.0)))
	assert_almost_eq(panel.position.x, start.x - 600.0, 0.5)
	assert_almost_eq(panel.position.y, start.y + 300.0, 0.5)
	assert_eq(_stored().anchor, Vector2(1.0, 0.0), "gespeichert erst beim Loslassen")

	header.gui_input.emit(_mouse_button(Vector2(20.0, 10.0), false))
	assert_lt(_stored().anchor.x, 1.0)
	assert_gt(_stored().anchor.y, 0.0)


func test_dragging_past_the_edge_keeps_the_meter_inside() -> void:
	var panel := build_bound_panel(new_tally())
	await wait_for_layout()
	var header := panel.get_header()

	header.gui_input.emit(_mouse_button(Vector2(20.0, 10.0), true))
	header.gui_input.emit(_motion(Vector2(-5000.0, -5000.0)))
	header.gui_input.emit(_mouse_button(Vector2(20.0, 10.0), false))

	assert_almost_eq(panel.position.x, panel.config.screen_margin_px, 0.5)
	assert_eq(_stored().anchor, Vector2(0.0, 0.0))


func test_a_lost_release_ends_the_drag_at_the_next_motion() -> void:
	# Kommt das Loslassen nicht an (Pause mitten im Ziehen), endet das Ziehen bei der nächsten
	# Bewegung ohne gedrückte Taste; danach verschiebt Bewegung nichts mehr.
	var panel := build_bound_panel(new_tally())
	await wait_for_layout()
	var header := panel.get_header()
	header.gui_input.emit(_mouse_button(Vector2(20.0, 10.0), true))
	header.gui_input.emit(_motion(Vector2(20.0 - 600.0, 10.0)))

	var hover := _motion(Vector2(20.0 - 900.0, 10.0))
	hover.button_mask = 0
	header.gui_input.emit(hover)
	var stored_anchor := _stored().anchor
	var resting_position := panel.position
	header.gui_input.emit(_motion(Vector2(20.0 - 1200.0, 10.0)))

	assert_lt(stored_anchor.x, 1.0, "gespeichert")
	assert_eq(_stored().anchor, stored_anchor)
	assert_eq(panel.position, resting_position)


func test_a_press_on_the_meter_holds_the_pointer_until_release() -> void:
	var panel := build_bound_panel(new_tally())
	await wait_for_layout()
	var inside := panel.get_global_rect().get_center()

	panel._input(_mouse_button(inside, true))
	assert_true(panel.is_holding_pointer())

	panel._input(_mouse_button(inside, false))
	assert_false(panel.is_holding_pointer())


func test_a_press_outside_or_on_a_hidden_meter_does_not_hold_the_pointer() -> void:
	var panel := build_bound_panel(new_tally())
	await wait_for_layout()

	panel._input(_mouse_button(Vector2(5.0, 1000.0), true))
	assert_false(panel.is_holding_pointer())

	panel._unhandled_input(_toggle_event())
	panel._input(_mouse_button(panel.get_global_rect().get_center(), true))
	assert_false(panel.is_holding_pointer())


func test_a_change_from_elsewhere_moves_the_meter() -> void:
	# „Position zurücksetzen“ im Einstellungen-Fenster geht über den `InterfaceService`.
	var panel := build_bound_panel(new_tally())
	await wait_for_layout()

	InterfaceService.apply_damage_meter_settings(_stored().with_anchor(Vector2(0.0, 0.0)))

	assert_almost_eq(panel.position.x, panel.config.screen_margin_px, 0.5)
