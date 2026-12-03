extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Etappe 5): `UiTile` ist eine Kachel, die man anklickt
# oder mit Enter/Leertaste auslöst (`activated`). Hover und Fokus heben sie leicht an
# (`UiMotion.hover`) und zeigen den Hover-Rahmen. Eine gesperrte Kachel (Etappe 7) lässt sich nicht
# auslösen.

var _tile: UiTile


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_tile = UiTile.new()
	_tile.custom_minimum_size = Vector2(200, 120)
	add_child_autofree(_tile)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _motion() -> UiMotionConfig:
	return InterfaceService.interface_config.motion


func _mouse(button: MouseButton, is_pressed: bool) -> InputEventMouseButton:
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = button
	mouse_event.pressed = is_pressed
	return mouse_event


func _click(button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	_tile._gui_input(_mouse(button, true))
	_tile._gui_input(_mouse(button, false))


func _accept() -> InputEventAction:
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true
	return accept


func test_a_tile_can_be_focused_and_shows_a_pointing_hand() -> void:
	assert_eq(_tile.focus_mode, Control.FOCUS_ALL)
	assert_eq(_tile.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND)
	assert_eq(_tile.theme_type_variation, &"Tile")


func test_a_click_activates_the_tile() -> void:
	watch_signals(_tile)

	_click()

	assert_signal_emitted(_tile, "activated")


func test_releasing_without_pressing_on_the_tile_does_nothing() -> void:
	watch_signals(_tile)

	_tile._gui_input(_mouse(MOUSE_BUTTON_LEFT, false))

	assert_signal_not_emitted(_tile, "activated")


func test_enter_or_space_activates_the_tile() -> void:
	watch_signals(_tile)

	_tile._gui_input(_accept())

	assert_signal_emitted(_tile, "activated")


func test_the_right_mouse_button_does_nothing() -> void:
	watch_signals(_tile)

	_click(MOUSE_BUTTON_RIGHT)

	assert_signal_not_emitted(_tile, "activated")


func test_hovering_lifts_the_tile_and_shows_the_hover_frame() -> void:
	_tile.mouse_entered.emit()

	assert_true(_tile.is_hovered())
	assert_eq(_tile.theme_type_variation, &"TileHover")
	await wait_seconds(_motion().tile_hover_duration_s + 0.1)
	assert_almost_eq(_tile.scale.x, _motion().tile_hover_scale, 0.001)


func test_leaving_lets_the_tile_down_again() -> void:
	_tile.mouse_entered.emit()
	_tile.mouse_exited.emit()

	await wait_seconds(_motion().tile_hover_duration_s + 0.1)

	assert_false(_tile.is_hovered())
	assert_eq(_tile.theme_type_variation, &"Tile")
	assert_almost_eq(_tile.scale.x, 1.0, 0.001)


func test_keyboard_focus_looks_like_hover() -> void:
	_tile.focus_entered.emit()

	assert_true(_tile.is_hovered())
	assert_eq(_tile.theme_type_variation, &"TileHover")


func test_with_reduced_motion_hover_lifts_at_once() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))

	_tile.mouse_entered.emit()

	assert_almost_eq(_tile.scale.x, _motion().tile_hover_scale, 0.001)


func test_the_tile_grows_from_its_center() -> void:
	assert_eq(_tile.pivot_offset_ratio, Vector2(0.5, 0.5))


func test_a_locked_tile_cannot_be_activated() -> void:
	_tile.is_locked = true
	watch_signals(_tile)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_tile._gui_input(click)
	click = click.duplicate() as InputEventMouseButton
	click.pressed = false
	_tile._gui_input(click)
	var enter := InputEventAction.new()
	enter.action = &"ui_accept"
	enter.pressed = true
	_tile._gui_input(enter)

	assert_signal_not_emitted(_tile, "activated")
	assert_eq(_tile.mouse_default_cursor_shape, Control.CURSOR_ARROW)


# PRD GUI-Untermenüs P14: Eine gesperrte Kachel hat eine dunklere Fläche (`TileLocked`); mit Hover
# oder Fokus zeigt sie wie jede Kachel den Hover-Rahmen, damit der Fokus sichtbar bleibt.
func test_a_locked_tile_has_its_own_surface_and_still_shows_the_focus() -> void:
	_tile.is_locked = true
	# Im Testlauf meldet Godot die Maus über der Kachel; ohne sie gilt die Fläche.
	_tile.mouse_exited.emit()

	assert_eq(_tile.theme_type_variation, &"TileLocked")
	_tile.focus_entered.emit()
	assert_eq(_tile.theme_type_variation, &"TileHover")
	_tile.focus_exited.emit()
	assert_eq(_tile.theme_type_variation, &"TileLocked")
	_tile.is_locked = false
	_tile.mouse_exited.emit()
	assert_eq(_tile.theme_type_variation, &"Tile")
