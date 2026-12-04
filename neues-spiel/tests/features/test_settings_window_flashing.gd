extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7a): Der Schalter „Blitzen verringern“ im
# Einstellungen-Fenster wirkt sofort, wird gespeichert und zeigt den gespeicherten Stand.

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


func test_the_switch_has_its_label_from_the_config() -> void:
	var window := _build_window()

	assert_eq(window.get_reduce_flashing_check().text, window.ui_config.reduce_flashing_label)
	assert_eq(window.ui_config.reduce_flashing_label, "Blitzen verringern")


func test_switching_reduces_flashing_at_once() -> void:
	var window := _build_window()
	window.open()

	window.get_reduce_flashing_check().button_pressed = true

	assert_true(InterfaceService.is_flashing_reduced())
	assert_false(InterfaceService.is_motion_reduced(), "nur dieser Schalter")


func test_the_switch_shows_the_saved_state() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_flashing(true))
	var window := _build_window()

	window.open()

	assert_true(window.get_reduce_flashing_check().button_pressed)
