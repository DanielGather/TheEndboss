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
