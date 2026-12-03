extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Etappe 3): Das Einstellungen-Fenster zoomt weich auf
# und zu (`UiMotion`). Es gilt sofort als geschlossen, verschwindet aber erst nach dem Zuzoomen.
# Der Schalter "Animationen reduzieren" wirkt sofort und wird gespeichert; "Standard" setzt ihn
# zurück.

const WindowScene = preload("res://src/features/settings/settings_window.tscn")

var _fake_repository: FakeSettingsRepository


func before_each() -> void:
	_fake_repository = FakeSettingsRepository.new()
	AudioTestHelper.install_probe([])
	AudioService.use_settings_repository(_fake_repository)
	InterfaceService.setup(InterfaceService.interface_config)
	InterfaceService.use_settings_repository(_fake_repository)


func after_each() -> void:
	AudioTestHelper.restore()
	InterfaceService.setup(InterfaceService.interface_config)


func _build_window() -> SettingsWindow:
	return add_child_autofree(WindowScene.instantiate()) as SettingsWindow


func _motion() -> UiMotionConfig:
	return InterfaceService.interface_config.motion


func _reduce_motion() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func test_opening_zooms_the_panel_in() -> void:
	var window := _build_window()

	window.open()

	assert_lt((window.get_node("%Panel") as Control).scale.x, 1.0)


func test_closing_reports_closed_at_once_and_hides_after_the_animation() -> void:
	var window := _build_window()
	window.open()

	window.close()

	assert_false(window.is_open())
	assert_true(window.visible, "blendet noch aus")
	await wait_seconds(_motion().window_close_duration_s + 0.1)
	assert_false(window.visible)


func test_opening_again_while_closing_keeps_the_window() -> void:
	var window := _build_window()
	window.open()
	window.close()

	window.open()
	await wait_seconds(_motion().window_close_duration_s + 0.1)

	assert_true(window.visible)
	assert_true(window.is_open())


func test_with_reduced_motion_the_window_hides_at_once() -> void:
	_reduce_motion()
	var window := _build_window()
	window.open()

	window.close()

	assert_false(window.visible)


func test_the_switch_reads_reduce_animations() -> void:
	var window := _build_window()

	assert_eq(window.get_reduce_motion_check().text, "Animationen reduzieren")


func test_the_switch_shows_the_current_setting() -> void:
	_reduce_motion()
	var window := _build_window()

	window.open()

	assert_true(window.get_reduce_motion_check().button_pressed)


func test_switching_reduce_motion_applies_and_saves() -> void:
	var window := _build_window()
	window.open()

	window.get_reduce_motion_check().button_pressed = true

	assert_true(InterfaceService.is_motion_reduced())
	assert_true(_fake_repository.ui_settings.reduce_motion)


func test_changing_the_ui_size_keeps_reduce_motion() -> void:
	_reduce_motion()
	var window := _build_window()
	window.open()

	window.get_scale_slider().value = 110.0

	assert_true(InterfaceService.is_motion_reduced())
	assert_eq(InterfaceService.get_settings().scale_percent, 110)


func test_defaults_turn_reduce_motion_back_off() -> void:
	_reduce_motion()
	var window := _build_window()
	window.open()

	window.get_defaults_button().pressed.emit()
	window.get_defaults_confirm_button().pressed.emit()

	assert_false(InterfaceService.is_motion_reduced())
	assert_false(window.get_reduce_motion_check().button_pressed)
