extends MainTestCase

# Neu, ohne TS-Vorlage (PRD Patchnotes im Spiel, A4 und A5): Die Hauptszene zeigt nach dem Laden
# einmal die Patchnotes, wenn die Version neuer ist als die zuletzt gesehene, und merkt die Version
# erst nach "OK". Ein Klick auf die Versionsnummer zeigt alle. Die Entscheidung selbst steht in
# `test_patch_notes_plan.gd`; hier geht es um die Verdrahtung. Einstellungen und Text sind
# Fälschungen (`UiStateTestCase` setzt die Vorgaben, kein Test berührt `user://`).

var settings: FakeSettingsRepository
var changelog_source: FakeChangelogSource


func before_each() -> void:
	super.before_each()
	settings = FakeSettingsRepository.new()
	changelog_source = FakeChangelogSource.new()
	MainScreen.default_settings_repository = settings
	MainScreen.default_changelog_source = changelog_source
	var current := BuildInfoAdapter.get_version()
	changelog_source.text = (
		"# Patchnotes\n\n## %s – 02.11.2026\n- Neu: etwas Neues\n\n" % current
		+ "## 0.0.1 – 01.11.2026\n- Erste Testversion\n"
	)


func _dialog_of(main: MainScreen) -> PatchNotesDialog:
	return main.get_node("%PatchNotesDialog") as PatchNotesDialog


func _click_version_label(main: MainScreen) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	(main.get_node("%VersionLabel") as Label).gui_input.emit(click)


func test_the_first_start_shows_nothing_and_remembers_the_current_version() -> void:
	var main := build_main()

	assert_false(_dialog_of(main).is_open())
	assert_eq(settings.saved_versions, [BuildInfoAdapter.get_version()] as Array[String])


func test_the_same_version_shows_nothing_and_saves_nothing() -> void:
	settings.last_seen_version = BuildInfoAdapter.get_version()

	var main := build_main()

	assert_false(_dialog_of(main).is_open())
	assert_eq(settings.saved_versions.size(), 0)


func test_an_update_shows_the_new_notes_and_remembers_the_version_only_after_ok() -> void:
	settings.last_seen_version = "0.0.1"

	var main := build_main()

	assert_true(_dialog_of(main).is_open())
	assert_string_contains(_dialog_of(main).get_text(), "Neu: etwas Neues")
	assert_eq(settings.saved_versions.size(), 0, "noch nicht gemerkt")

	(_dialog_of(main).get_node("%CloseButton") as Button).pressed.emit()

	assert_eq(settings.saved_versions, [BuildInfoAdapter.get_version()] as Array[String])


func test_a_second_start_after_ok_shows_nothing_again() -> void:
	settings.last_seen_version = "0.0.1"
	var first_main := build_main()
	(_dialog_of(first_main).get_node("%CloseButton") as Button).pressed.emit()

	var second_main := build_main()

	assert_false(_dialog_of(second_main).is_open())


func test_a_start_without_ok_shows_the_notes_again_next_time() -> void:
	settings.last_seen_version = "0.0.1"
	build_main()

	var second_main := build_main()

	assert_true(_dialog_of(second_main).is_open())


func test_a_downgrade_shows_nothing_and_keeps_the_remembered_version() -> void:
	settings.last_seen_version = "9.9.9"

	var main := build_main()

	assert_false(_dialog_of(main).is_open())
	assert_eq(settings.saved_versions.size(), 0)
	assert_eq(settings.last_seen_version, "9.9.9")


func test_a_missing_entry_for_the_new_version_shows_no_dialog_but_remembers_it() -> void:
	settings.last_seen_version = "0.0.1"
	changelog_source.text = "# Patchnotes\n"

	var main := build_main()

	assert_false(_dialog_of(main).is_open())
	assert_eq(settings.saved_versions, [BuildInfoAdapter.get_version()] as Array[String])


func test_an_unwritable_settings_file_does_not_crash() -> void:
	settings.last_seen_version = "0.0.1"
	settings.save_outcome = Outcome.failure(ErrorCodes.SETTINGS_WRITE_FAILED, "kaputt")
	var main := build_main()

	(_dialog_of(main).get_node("%CloseButton") as Button).pressed.emit()

	assert_push_error("SETTINGS_WRITE_FAILED")
	assert_false(_dialog_of(main).is_open())


func test_a_click_on_the_version_label_shows_all_notes() -> void:
	settings.last_seen_version = BuildInfoAdapter.get_version()
	var main := build_main()

	_click_version_label(main)

	assert_true(_dialog_of(main).is_open())
	assert_string_contains(_dialog_of(main).get_text(), "Neu: etwas Neues")
	assert_string_contains(_dialog_of(main).get_text(), "Erste Testversion")


func test_closing_the_notes_opened_by_a_click_remembers_nothing() -> void:
	settings.last_seen_version = BuildInfoAdapter.get_version()
	var main := build_main()
	_click_version_label(main)

	(_dialog_of(main).get_node("%CloseButton") as Button).pressed.emit()

	assert_eq(settings.saved_versions.size(), 0)


func test_the_version_label_reacts_to_the_mouse() -> void:
	var main := build_main()
	var label := main.get_node("%VersionLabel") as Label

	assert_eq(label.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(label.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND)


func test_a_right_click_on_the_version_label_does_nothing() -> void:
	settings.last_seen_version = BuildInfoAdapter.get_version()
	var main := build_main()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true

	(main.get_node("%VersionLabel") as Label).gui_input.emit(click)

	assert_false(_dialog_of(main).is_open())


func test_a_load_failure_postpones_the_check_until_the_game_runs() -> void:
	settings.last_seen_version = "0.0.1"
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")

	var main := build_main()

	assert_push_error("SAVE_FILE_CORRUPT")
	assert_false(_dialog_of(main).is_open(), "ohne Spiel keine Patchnotes")
	assert_eq(settings.saved_versions.size(), 0)

	repository.load_outcome = null
	GameState.start_new_character_after_load_failure()

	assert_true(_dialog_of(main).is_open())


func test_the_button_in_the_bottom_corner_shows_all_notes() -> void:
	settings.last_seen_version = BuildInfoAdapter.get_version()
	var main := build_main()
	var button := main.get_node("%PatchNotesButton") as Button

	assert_eq(button.text, "Patchnotes")
	button.pressed.emit()

	assert_true(_dialog_of(main).is_open())
	assert_string_contains(_dialog_of(main).get_text(), "Neu: etwas Neues")
	assert_string_contains(_dialog_of(main).get_text(), "Erste Testversion")


func test_the_button_stands_at_the_bottom_of_the_sidebar_before_quit() -> void:
	var main := build_main()
	var button := main.get_node("%PatchNotesButton") as Button

	assert_true(main.get_node("%Sidebar").is_ancestor_of(button))
	assert_eq(button.get_index() + 1, main.get_node("%QuitButton").get_index())


func test_closing_the_notes_opened_by_the_button_remembers_nothing() -> void:
	settings.last_seen_version = BuildInfoAdapter.get_version()
	var main := build_main()
	(main.get_node("%PatchNotesButton") as Button).pressed.emit()

	(_dialog_of(main).get_node("%CloseButton") as Button).pressed.emit()

	assert_eq(settings.saved_versions.size(), 0)


# Neu (PRD GUI-Untermenüs P18): Der Enzyklopädie-Knopf der Patchnotes schließt sie (nach einem
# Update ist die Version damit gemerkt) und zeigt „Erste Schritte“.
func test_the_encyclopedia_button_of_the_notes_opens_first_steps_and_remembers_the_version(
) -> void:
	settings.last_seen_version = "0.0.1"
	var main := build_main()
	var dialog := _dialog_of(main)
	var screen := main.get_panel(FeatureFlags.Feature.ENCYCLOPEDIA) as EncyclopediaScreen

	dialog.get_encyclopedia_button().pressed.emit()

	assert_false(dialog.is_open())
	assert_eq(settings.saved_versions, [BuildInfoAdapter.get_version()] as Array[String])
	assert_true(screen.visible)
	var tabs := screen.get_node("%PageTabs") as UiTabs
	assert_eq(
		screen.get_page_titles()[tabs.get_selected()],
		screen.get_info_panel().texts.get_category_label(InfoSection.Category.FIRST_STEPS)
	)
