extends MainTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 3): Der Knopf in der Kopfzeile öffnet das Einstellungen-
# Fenster, und die Hauptszene verdrahtet das `SettingsRepository` mit dem `AudioService`: Die
# gespeicherten Lautstärken gelten ab dem Start.


func after_each() -> void:
	AudioTestHelper.restore()
	super.after_each()


func _settings_window(main: MainScreen) -> SettingsWindow:
	return main.get_node("%SettingsWindow") as SettingsWindow


func test_the_settings_button_sits_in_the_sidebar_with_the_text_of_the_config() -> void:
	var main := build_main()
	var button := main.get_node("%SettingsButton") as Button

	assert_eq(button.text, _settings_window(main).ui_config.open_button)
	assert_true(main.get_node("%Sidebar").is_ancestor_of(button), "Seitenleiste")


func test_the_settings_window_is_closed_at_the_start() -> void:
	var main := build_main()

	assert_false(_settings_window(main).is_open())


func test_the_settings_button_opens_the_window() -> void:
	var main := build_main()

	(main.get_node("%SettingsButton") as Button).pressed.emit()

	assert_true(_settings_window(main).is_open())


func test_saved_volumes_of_the_repository_apply_at_the_start() -> void:
	var fake_repository := MainScreen.default_settings_repository as FakeSettingsRepository
	fake_repository.audio_settings = AudioSettings.create(0.1, 0.2, 0.3, 0.4, true)

	build_main()

	assert_almost_eq(AudioService.get_settings().sfx, 0.3, 0.0001)
	assert_true(AudioService.get_settings().is_muted)


func test_without_saved_volumes_the_defaults_apply() -> void:
	build_main()

	assert_almost_eq(
		AudioService.get_settings().master, AudioService.get_default_settings().master, 0.0001
	)


func test_a_change_in_the_window_is_saved_through_the_repository_of_the_main_scene() -> void:
	var fake_repository := MainScreen.default_settings_repository as FakeSettingsRepository
	var main := build_main()
	_settings_window(main).open()

	_settings_window(main).get_slider(AudioBus.Id.MASTER).value = 45.0
	_settings_window(main).close()

	assert_almost_eq(fake_repository.audio_settings.master, 0.45, 0.0001)


# Neu (PRD GUI-Untermenüs P17): Der Enzyklopädie-Knopf der Einstellungen schließt sie und zeigt
# „Erste Schritte“ mit der Steuerung.
func test_the_encyclopedia_button_of_the_settings_opens_first_steps() -> void:
	var main := build_main()
	var window := _settings_window(main)
	var screen := main.get_panel(FeatureFlags.Feature.ENCYCLOPEDIA) as EncyclopediaScreen
	window.open()

	window.get_encyclopedia_button().pressed.emit()

	assert_false(window.is_open())
	assert_true(screen.visible)
	var tabs := screen.get_node("%PageTabs") as UiTabs
	assert_eq(
		screen.get_page_titles()[tabs.get_selected()],
		screen.get_info_panel().texts.get_category_label(InfoSection.Category.FIRST_STEPS)
	)
