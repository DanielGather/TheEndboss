extends GutTest

# Neu (PRD Damage-Meter A5, Etappe 5): Alternative zum Ziehen: Im Abschnitt „Darstellung“ setzt
# „Position zurücksetzen“ das Live-Meter an seine Startlage (oben rechts); die Sichtbarkeit bleibt,
# gespeichert wird sofort.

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


func _reset_button(window: SettingsWindow) -> Button:
	return window.get_node("%ResetMeterButton") as Button


func test_the_button_has_its_text_from_the_meter_config() -> void:
	var window := _build_window()

	assert_eq(_reset_button(window).text, "Position zurücksetzen")


func test_the_button_stands_in_the_display_section() -> void:
	var window := _build_window()
	var content := _reset_button(window).get_parent()

	var display_index := content.get_node("%DisplaySectionLabel").get_index()
	var controls_index := content.get_node("%ControlsSectionLabel").get_index()
	assert_between(_reset_button(window).get_index(), display_index, controls_index)


func test_pressing_it_puts_the_meter_back_top_right_and_keeps_it_hidden() -> void:
	var window := _build_window()
	window.open()
	_fake_repository.damage_meter_settings = DamageMeterSettings.create(false, Vector2(0.1, 0.9))
	InterfaceService.use_settings_repository(_fake_repository)

	_reset_button(window).pressed.emit()

	var stored := _fake_repository.damage_meter_settings
	assert_eq(stored.anchor, Vector2(1.0, 0.0))
	assert_false(stored.is_shown)
