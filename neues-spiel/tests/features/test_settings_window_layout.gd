extends GutTest

# Neu (PRD GUI-Untermenüs P17, 4.13): Aufbau und Tastatur des Einstellungen-Fensters. Kopfzeile mit
# Titel links und Enzyklopädie-Knopf rechts; Abschnitte Ton · Darstellung · Steuerung (Verweis auf
# die Enzyklopädie); „Standard“ fragt erst kurz nach (Fokus „Abbrechen“); Startfokus auf dem
# ersten Regler, Pfeiltasten bedienen die Regler, Esc schließt bzw. bricht die Rückfrage ab.

const WindowScene = preload("res://src/features/settings/settings_window.tscn")

var _fake_repository: FakeSettingsRepository


func before_each() -> void:
	_fake_repository = FakeSettingsRepository.new()
	AudioTestHelper.install_probe([])
	AudioService.use_settings_repository(_fake_repository)
	AudioService.apply_settings(AudioSettings.create(0.8, 0.6, 0.8, 0.7))
	InterfaceService.setup(InterfaceService.interface_config)
	InterfaceService.use_settings_repository(_fake_repository)


func after_each() -> void:
	AudioTestHelper.restore()
	AudioService.apply_settings(AudioService.get_default_settings())
	InterfaceService.setup(InterfaceService.interface_config)


func _build_window(shows_encyclopedia: bool = true) -> SettingsWindow:
	var window := WindowScene.instantiate() as SettingsWindow
	window.shows_encyclopedia = shows_encyclopedia
	return add_child_autofree(window) as SettingsWindow


func _action(action_name: StringName) -> InputEventAction:
	var action_event := InputEventAction.new()
	action_event.action = action_name
	action_event.pressed = true
	return action_event


func test_the_head_has_the_title_left_and_the_encyclopedia_button_right() -> void:
	var window := _build_window()
	var title_label := window.get_node("%TitleLabel") as Label
	var button := window.get_encyclopedia_button()

	assert_eq(title_label.text, window.ui_config.title)
	assert_eq(title_label.get_parent(), button.get_parent(), "eine Kopfzeile")
	assert_lt(title_label.get_index(), button.get_index(), "Titel links, Knopf rechts")
	assert_eq(button.page, InfoSection.Category.FIRST_STEPS)
	assert_true(button.visible)


func test_the_sections_are_sound_display_and_controls() -> void:
	var window := _build_window()

	assert_eq(
		window.get_section_titles(),
		["Ton", "Darstellung", "Steuerung"] as Array[String],
	)


func test_the_controls_section_points_to_the_encyclopedia() -> void:
	var window := _build_window()

	var hint := window.get_node("%ControlsHintLabel") as Label

	assert_eq(hint.text, window.ui_config.controls_hint)
	assert_string_contains(hint.text, "Enzyklopädie")
	assert_true(hint.visible)


func test_the_encyclopedia_button_closes_the_window_and_asks_for_first_steps() -> void:
	var window := _build_window()
	window.open()
	watch_signals(window)

	window.get_encyclopedia_button().pressed.emit()

	assert_false(window.is_open())
	assert_signal_emitted_with_parameters(
		window, "encyclopedia_requested", [InfoSection.Category.FIRST_STEPS, ""]
	)
	assert_eq(_fake_repository.audio_save_count, 1, "Schließen speichert")


func test_without_encyclopedia_the_button_is_hidden_and_the_hint_stays() -> void:
	var window := _build_window(false)

	assert_false(window.get_encyclopedia_button().visible)
	assert_true((window.get_node("%ControlsHintLabel") as Label).visible)


func test_the_pause_menu_shows_the_settings_without_encyclopedia_button() -> void:
	var menu := (load("res://src/ui/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	add_child_autofree(menu)

	var window := menu.get_node("%SettingsWindow") as SettingsWindow

	assert_false(window.shows_encyclopedia)
	assert_false(window.get_encyclopedia_button().visible)


func test_arrow_right_raises_the_focused_first_slider_by_one_step() -> void:
	var window := _build_window()
	window.open()
	await wait_physics_frames(2)
	assert_true(window.get_slider(AudioBus.Id.MASTER).has_focus(), "Startfokus")

	get_viewport().push_input(_action(&"ui_right"))

	assert_eq(window.get_slider(AudioBus.Id.MASTER).value, 85.0)


func test_arrow_left_lowers_the_focused_slider() -> void:
	var window := _build_window()
	window.open()
	await wait_physics_frames(2)

	get_viewport().push_input(_action(&"ui_left"))

	assert_eq(window.get_slider(AudioBus.Id.MASTER).value, 75.0)


func test_arrow_down_moves_the_focus_to_the_next_slider() -> void:
	var window := _build_window()
	window.open()
	await wait_physics_frames(2)

	get_viewport().push_input(_action(&"ui_down"))

	assert_true(window.get_slider(AudioBus.Id.AMBIENCE).has_focus())


func test_defaults_first_ask_and_change_nothing() -> void:
	var window := _build_window()
	window.open()
	window.get_slider(AudioBus.Id.MASTER).value = 5.0

	window.get_defaults_button().pressed.emit()

	assert_true(window.is_asking_for_defaults())
	assert_eq(window.get_slider(AudioBus.Id.MASTER).value, 5.0)
	assert_almost_eq(AudioService.get_settings().master, 0.05, 0.0001)
	assert_eq(_fake_repository.audio_save_count, 0)
	assert_false(window.get_defaults_button().is_visible_in_tree(), "Knopfzeile weicht der Frage")
	assert_true(window.get_defaults_cancel_button().has_focus(), "Fokus auf Abbrechen")


func test_the_question_names_what_is_reset_and_what_stays() -> void:
	var window := _build_window()
	window.open()

	window.get_defaults_button().pressed.emit()

	var question := (window.get_node("%DefaultsQuestionLabel") as Label).text
	assert_eq(question, window.ui_config.defaults_question)
	assert_string_contains(question, "UI-Größe")
	assert_string_contains(question, "Ton aus")


func test_confirming_resets_saves_and_gives_the_focus_back() -> void:
	var window := _build_window()
	window.open()
	window.get_slider(AudioBus.Id.MASTER).value = 5.0
	window.get_defaults_button().pressed.emit()

	window.get_defaults_confirm_button().pressed.emit()

	var default_master := AudioService.get_default_settings().master
	assert_almost_eq(AudioService.get_settings().master, default_master, 0.0001)
	assert_eq(_fake_repository.audio_save_count, 1)
	assert_false(window.is_asking_for_defaults())
	assert_true(window.get_defaults_button().has_focus())


func test_cancelling_keeps_the_values_and_gives_the_focus_back() -> void:
	var window := _build_window()
	window.open()
	window.get_slider(AudioBus.Id.MASTER).value = 5.0
	window.get_defaults_button().pressed.emit()

	window.get_defaults_cancel_button().pressed.emit()

	assert_almost_eq(AudioService.get_settings().master, 0.05, 0.0001)
	assert_eq(_fake_repository.audio_save_count, 0)
	assert_false(window.is_asking_for_defaults())
	assert_true(window.get_defaults_button().has_focus())


func test_escape_during_the_question_cancels_it_and_keeps_the_window_open() -> void:
	var window := _build_window()
	window.open()
	window.get_defaults_button().pressed.emit()

	window._unhandled_input(_action(&"ui_cancel"))

	assert_true(window.is_open())
	assert_false(window.is_asking_for_defaults())
	assert_true(window.get_defaults_button().has_focus())


func test_reopening_shows_no_question() -> void:
	var window := _build_window()
	window.open()
	window.get_defaults_button().pressed.emit()
	window.close()

	window.open()

	assert_false(window.is_asking_for_defaults())
	assert_true(window.get_defaults_button().is_visible_in_tree())
