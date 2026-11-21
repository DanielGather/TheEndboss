extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Etappe 3): `UiMotion` lässt Fenster weich aus ihrer
# Mitte aufzoomen und schneller wieder zuzoomen; der Abdunkler blendet mit. Mit "Animationen
# reduzieren" stehen sie sofort im Endzustand. Wer während des Schließens wieder öffnet, unterbricht
# das Schließen. Zeiten aus der echten `UiMotionConfig`.

var _panel: Control
var _dimmer: Control


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_dimmer = Control.new()
	_panel = Control.new()
	add_child_autofree(_dimmer)
	add_child_autofree(_panel)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _motion() -> UiMotionConfig:
	return InterfaceService.interface_config.motion


func _reduce_motion() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func test_opening_starts_small_and_transparent() -> void:
	UiMotion.pop_in(_panel, _dimmer)

	assert_almost_eq(_panel.scale.x, _motion().window_start_scale, 0.001)
	assert_almost_eq(_panel.modulate.a, 0.0, 0.001)
	assert_almost_eq(_dimmer.modulate.a, 0.0, 0.001)


func test_opening_ends_at_full_size_and_opacity() -> void:
	UiMotion.pop_in(_panel, _dimmer)

	await wait_seconds(_motion().window_open_duration_s + 0.1)

	assert_almost_eq(_panel.scale.x, 1.0, 0.001)
	assert_almost_eq(_panel.modulate.a, 1.0, 0.001)
	assert_almost_eq(_dimmer.modulate.a, 1.0, 0.001)


func test_the_window_grows_from_its_center() -> void:
	UiMotion.pop_in(_panel, _dimmer)

	assert_eq(_panel.pivot_offset_ratio, Vector2(0.5, 0.5))


func test_with_reduced_motion_opening_is_instant() -> void:
	_reduce_motion()

	UiMotion.pop_in(_panel, _dimmer)

	assert_almost_eq(_panel.scale.x, 1.0, 0.001)
	assert_almost_eq(_panel.modulate.a, 1.0, 0.001)
	assert_almost_eq(_dimmer.modulate.a, 1.0, 0.001)


func test_closing_calls_back_after_the_animation() -> void:
	var closed: Array[bool] = [false]

	UiMotion.pop_out(_panel, _dimmer, func() -> void: closed[0] = true)

	assert_false(closed[0], "erst nach dem Zuzoomen")
	await wait_seconds(_motion().window_close_duration_s + 0.1)
	assert_true(closed[0])
	assert_almost_eq(_panel.modulate.a, 0.0, 0.001)
	assert_almost_eq(_dimmer.modulate.a, 0.0, 0.001)


func test_with_reduced_motion_closing_calls_back_at_once() -> void:
	_reduce_motion()
	var closed: Array[bool] = [false]

	UiMotion.pop_out(_panel, _dimmer, func() -> void: closed[0] = true)

	assert_true(closed[0])


func test_opening_again_cancels_a_running_close() -> void:
	var closed: Array[bool] = [false]
	UiMotion.pop_out(_panel, _dimmer, func() -> void: closed[0] = true)

	UiMotion.pop_in(_panel, _dimmer)
	await wait_seconds(_motion().window_open_duration_s + 0.1)

	assert_false(closed[0], "das Schließen ist abgebrochen")
	assert_almost_eq(_panel.modulate.a, 1.0, 0.001)


# --- Marker und Seiten (Etappe 4) ---


func test_a_marker_glides_to_its_target() -> void:
	var target := Rect2(Vector2(10, 120), Vector2(200, 40))

	UiMotion.slide_to(_panel, target)

	assert_ne(Rect2(_panel.position, _panel.size), target, "erst unterwegs")
	await wait_seconds(_motion().marker_move_duration_s + 0.1)
	assert_eq(Rect2(_panel.position, _panel.size), target)


func test_with_reduced_motion_a_marker_jumps() -> void:
	_reduce_motion()
	var target := Rect2(Vector2(10, 120), Vector2(200, 40))

	UiMotion.slide_to(_panel, target)

	assert_eq(Rect2(_panel.position, _panel.size), target)


func test_a_page_comes_from_below_and_becomes_opaque() -> void:
	_panel.position = Vector2(0, 30)

	UiMotion.fade_slide_in(_panel)

	assert_almost_eq(_panel.modulate.a, 0.0, 0.001)
	assert_almost_eq(_panel.position.y, 30.0 + _motion().page_slide_px, 0.001)
	await wait_seconds(_motion().page_fade_duration_s + 0.1)
	assert_almost_eq(_panel.modulate.a, 1.0, 0.001)
	assert_almost_eq(_panel.position.y, 30.0, 0.001)


func test_with_reduced_motion_a_page_is_there_at_once() -> void:
	_reduce_motion()
	_panel.position = Vector2(0, 30)

	UiMotion.fade_slide_in(_panel)

	assert_almost_eq(_panel.modulate.a, 1.0, 0.001)
	assert_almost_eq(_panel.position.y, 30.0, 0.001)
