extends GutTest

# Neu, ohne TS-Vorlage (PRD Sound-System 3 und 10): Das Einstellungen-Fenster spricht nur mit dem
# `AudioService`: Ein Regler wirkt sofort, gespeichert wird beim Loslassen, beim Schalter, bei
# "Standard" und beim Schließen; ein Speicherfehler wird gemeldet; Esc schließt. Die Probetöne
# prüft `test_settings_window_preview.gd`.

const WindowScene = preload("res://src/features/settings/settings_window.tscn")

var _fake_repository: FakeSettingsRepository
var _original_bus_state: Dictionary[AudioBus.Id, Array] = {}


func before_each() -> void:
	for bus_id: AudioBus.Id in AudioBus.Id.values():
		var bus_index := AudioServer.get_bus_index(AudioBus.bus_name(bus_id))
		_original_bus_state[bus_id] = [
			AudioServer.get_bus_volume_db(bus_index), AudioServer.is_bus_mute(bus_index)
		]
	_fake_repository = FakeSettingsRepository.new()
	AudioTestHelper.install_probe([])
	AudioService.use_settings_repository(_fake_repository)


func after_each() -> void:
	AudioTestHelper.restore()
	for bus_id: AudioBus.Id in AudioBus.Id.values():
		var bus_index := AudioServer.get_bus_index(AudioBus.bus_name(bus_id))
		AudioServer.set_bus_volume_db(bus_index, _original_bus_state[bus_id][0])
		AudioServer.set_bus_mute(bus_index, _original_bus_state[bus_id][1])


func _build_window() -> SettingsWindow:
	return add_child_autofree(WindowScene.instantiate()) as SettingsWindow


func _escape_event() -> InputEventAction:
	var escape_event := InputEventAction.new()
	escape_event.action = &"ui_cancel"
	escape_event.pressed = true
	return escape_event


func test_the_window_is_closed_until_opened() -> void:
	var window := _build_window()

	assert_false(window.is_open())


func test_opening_shows_the_current_volumes_and_focuses_the_first_slider() -> void:
	AudioService.apply_settings(AudioSettings.create(0.8, 0.6, 0.35, 0.7))
	var window := _build_window()

	window.open()

	assert_true(window.is_open())
	assert_eq(window.get_slider(AudioBus.Id.MASTER).value, 80.0)
	assert_eq(window.get_slider(AudioBus.Id.AMBIENCE).value, 60.0)
	assert_eq(window.get_slider(AudioBus.Id.SFX).value, 35.0)
	assert_eq(window.get_slider(AudioBus.Id.UI).value, 70.0)
	assert_eq(window.get_percent_text(AudioBus.Id.SFX), "35 %")
	assert_true(window.get_slider(AudioBus.Id.MASTER).has_focus())


func test_the_sliders_go_from_zero_to_one_hundred_in_steps_of_five() -> void:
	var window := _build_window()

	var slider := window.get_slider(AudioBus.Id.MASTER)

	assert_eq(slider.min_value, 0.0)
	assert_eq(slider.max_value, 100.0)
	assert_eq(slider.step, 5.0)


func test_a_slider_applies_the_volume_at_once_to_its_bus() -> void:
	var window := _build_window()
	window.open()

	window.get_slider(AudioBus.Id.AMBIENCE).value = 40.0

	assert_almost_eq(AudioService.get_settings().ambience, 0.4, 0.0001)
	var bus_index := AudioServer.get_bus_index(AudioBus.bus_name(AudioBus.Id.AMBIENCE))
	assert_almost_eq(AudioServer.get_bus_volume_db(bus_index), linear_to_db(0.4), 0.001)
	assert_eq(window.get_percent_text(AudioBus.Id.AMBIENCE), "40 %")


func test_each_slider_changes_only_its_own_channel() -> void:
	AudioService.apply_settings(AudioSettings.create(0.8, 0.6, 0.8, 0.7))
	var window := _build_window()
	window.open()

	window.get_slider(AudioBus.Id.SFX).value = 10.0

	assert_almost_eq(AudioService.get_settings().sfx, 0.1, 0.0001)
	assert_almost_eq(AudioService.get_settings().master, 0.8, 0.0001)
	assert_almost_eq(AudioService.get_settings().ambience, 0.6, 0.0001)
	assert_almost_eq(AudioService.get_settings().ui, 0.7, 0.0001)


func test_a_volume_of_zero_mutes_the_bus() -> void:
	var window := _build_window()
	window.open()

	window.get_slider(AudioBus.Id.SFX).value = 0.0

	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Sfx")))


func test_a_value_change_alone_does_not_save() -> void:
	var window := _build_window()
	window.open()

	window.get_slider(AudioBus.Id.MASTER).value = 55.0

	assert_eq(_fake_repository.audio_save_count, 0)


func test_releasing_the_slider_saves() -> void:
	var window := _build_window()
	window.open()
	window.get_slider(AudioBus.Id.MASTER).value = 55.0

	window.get_slider(AudioBus.Id.MASTER).drag_ended.emit(true)

	assert_eq(_fake_repository.audio_save_count, 1)
	assert_almost_eq(_fake_repository.audio_settings.master, 0.55, 0.0001)


func test_closing_saves_and_reports_closed() -> void:
	var window := _build_window()
	window.open()
	window.get_slider(AudioBus.Id.UI).value = 25.0
	watch_signals(window)

	window.get_close_button().pressed.emit()

	assert_false(window.is_open())
	assert_signal_emitted(window, "closed")
	assert_eq(_fake_repository.audio_save_count, 1)
	assert_almost_eq(_fake_repository.audio_settings.ui, 0.25, 0.0001)


func test_escape_closes_and_saves() -> void:
	var window := _build_window()
	window.open()

	window._unhandled_input(_escape_event())

	assert_false(window.is_open())
	assert_eq(_fake_repository.audio_save_count, 1)


func test_escape_does_nothing_while_closed() -> void:
	var window := _build_window()
	watch_signals(window)

	window._unhandled_input(_escape_event())

	assert_signal_not_emitted(window, "closed")


func test_sound_off_applies_at_once_and_saves() -> void:
	var window := _build_window()
	window.open()

	window.get_muted_check().button_pressed = true

	assert_true(AudioService.get_settings().is_muted)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Master")))
	assert_eq(_fake_repository.audio_save_count, 1)
	assert_true(_fake_repository.audio_settings.is_muted)


func test_the_sound_off_switch_shows_the_current_state_when_opened() -> void:
	AudioService.apply_settings(AudioSettings.create(0.8, 0.6, 0.8, 0.7, true))
	var window := _build_window()

	window.open()

	assert_true(window.get_muted_check().button_pressed)


func test_defaults_reset_the_volumes_and_save() -> void:
	var window := _build_window()
	window.open()
	window.get_slider(AudioBus.Id.MASTER).value = 5.0
	var default_settings := AudioService.get_default_settings()

	window.get_defaults_button().pressed.emit()
	window.get_defaults_confirm_button().pressed.emit()

	assert_almost_eq(AudioService.get_settings().master, default_settings.master, 0.0001)
	assert_eq(window.get_slider(AudioBus.Id.MASTER).value, roundf(default_settings.master * 100.0))
	assert_eq(_fake_repository.audio_save_count, 1)


func test_a_failing_save_shows_a_message_and_the_values_stay() -> void:
	_fake_repository.save_audio_outcome = Outcome.failure(ErrorCodes.SETTINGS_WRITE_FAILED, "voll")
	var window := _build_window()
	window.open()
	window.get_slider(AudioBus.Id.MASTER).value = 30.0

	window.get_slider(AudioBus.Id.MASTER).drag_ended.emit(true)

	assert_ne(window.get_error_text(), "")
	assert_almost_eq(AudioService.get_settings().master, 0.3, 0.0001)
	assert_push_error("SETTINGS_WRITE_FAILED")


func test_a_successful_save_shows_no_message() -> void:
	var window := _build_window()
	window.open()

	window.get_slider(AudioBus.Id.MASTER).drag_ended.emit(true)

	assert_eq(window.get_error_text(), "")
