extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung 3): Der Abschnitt „Darstellung“ des Einstellungen-
# Fensters mit dem Regler „UI-Größe“. Beim Ziehen zeigt er nur den Wert (sonst wüchse der Regler
# unter der Maus), beim Loslassen wirkt und speichert er; Pfeiltasten wirken sofort. „Standard“
# setzt ihn zurück. Das Fenster spricht nur mit dem `InterfaceService`.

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


func _percent(scale_percent: int) -> UiSettings:
	return UiSettings.create(scale_percent, InterfaceService.interface_config)


func test_the_display_section_has_the_ui_size_slider() -> void:
	var window := _build_window()

	assert_eq(window.get_node("%DisplaySectionLabel").text, window.ui_config.display_section_title)
	assert_eq(window.get_scale_name_text(), "UI-Größe")


func test_the_slider_uses_the_limits_and_steps_of_the_config() -> void:
	var limits := InterfaceService.interface_config
	var window := _build_window()

	var slider := window.get_scale_slider()

	assert_eq(slider.min_value, float(limits.min_percent))
	assert_eq(slider.max_value, float(limits.max_percent))
	assert_eq(slider.step, float(limits.step_percent))


func test_opening_shows_the_current_ui_size() -> void:
	InterfaceService.apply_settings(_percent(115))
	var window := _build_window()

	window.open()

	assert_eq(window.get_scale_slider().value, 115.0)
	assert_eq(window.get_scale_percent_text(), "115 %")


func test_dragging_shows_the_value_but_does_not_apply_it() -> void:
	var window := _build_window()
	window.open()

	window.get_scale_slider().drag_started.emit()
	window.get_scale_slider().value = 85.0

	assert_eq(window.get_scale_percent_text(), "85 %")
	assert_eq(InterfaceService.get_settings().scale_percent, 100)
	assert_eq(_fake_repository.ui_save_count, 0)


func test_releasing_the_slider_applies_and_saves() -> void:
	var window := _build_window()
	window.open()
	window.get_scale_slider().drag_started.emit()
	window.get_scale_slider().value = 85.0

	window.get_scale_slider().drag_ended.emit(true)

	assert_eq(InterfaceService.get_settings().scale_percent, 85)
	assert_eq(_fake_repository.ui_save_count, 1)
	assert_eq(_fake_repository.ui_settings.scale_percent, 85)


func test_a_change_without_dragging_applies_at_once() -> void:
	var window := _build_window()
	window.open()

	window.get_scale_slider().value = 110.0

	assert_eq(InterfaceService.get_settings().scale_percent, 110)
	assert_eq(window.get_scale_percent_text(), "110 %")


func test_after_a_drag_the_next_keyboard_change_applies_at_once() -> void:
	var window := _build_window()
	window.open()
	window.get_scale_slider().drag_started.emit()
	window.get_scale_slider().drag_ended.emit(false)

	window.get_scale_slider().value = 120.0

	assert_eq(InterfaceService.get_settings().scale_percent, 120)


func test_closing_saves_the_ui_size() -> void:
	var window := _build_window()
	window.open()
	window.get_scale_slider().value = 95.0

	window.close()

	assert_eq(_fake_repository.ui_settings.scale_percent, 95)


func test_defaults_reset_the_ui_size_and_save() -> void:
	var window := _build_window()
	window.open()
	window.get_scale_slider().value = 125.0

	window.get_defaults_button().pressed.emit()
	window.get_defaults_confirm_button().pressed.emit()

	var default_percent := InterfaceService.get_default_settings().scale_percent
	assert_eq(InterfaceService.get_settings().scale_percent, default_percent)
	assert_eq(window.get_scale_slider().value, float(default_percent))
	assert_eq(_fake_repository.ui_settings.scale_percent, default_percent)


func test_a_failing_save_of_the_ui_size_shows_a_message() -> void:
	_fake_repository.save_ui_outcome = Outcome.failure(ErrorCodes.SETTINGS_WRITE_FAILED, "voll")
	var window := _build_window()
	window.open()
	window.get_scale_slider().value = 90.0

	window.get_scale_slider().drag_ended.emit(true)

	assert_ne(window.get_error_text(), "")
	assert_eq(InterfaceService.get_settings().scale_percent, 90)
	assert_push_error("SETTINGS_WRITE_FAILED")
