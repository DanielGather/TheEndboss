extends UiStateTestCase

# Neu, ohne TS-Vorlage (Beschlüsse 29 und 34): Lässt sich der Spielstand nicht laden, erklärt der
# Dialog in einem deutschen Satz, was passiert ist und was jeder Knopf tut, und nennt darunter klein
# Fehlercode und Dateipfad. Zwei Wege: "Neu anfangen" (die beschädigte Datei wird vorher als
# `savegame.corrupt-<Zeit>.json` gesichert, nie gelöscht) und "Beenden" (nichts wird angefasst). Der
# Dialog liest nur den `GameState` (Beschluss 35) und ist nur im Zustand `LOAD_FAILED` zu sehen.
# "Beenden" meldet er per Signal an die Hauptszene (`get_tree().quit()`).

const LoadFailureDialogScene = preload("res://src/features/main/load_failure_dialog.tscn")


func _build_dialog() -> LoadFailureDialog:
	var dialog := add_child_autofree(LoadFailureDialogScene.instantiate()) as LoadFailureDialog
	watch_signals(dialog)
	return dialog


func _fail_to_load(code: String = ErrorCodes.SAVE_FILE_CORRUPT, message: String = "kaputt") -> void:
	repository.load_outcome = Outcome.failure(code, message)
	GameState.start()
	assert_push_error(code)


func _label_text(dialog: LoadFailureDialog, node_name: String) -> String:
	return (dialog.get_node("%" + node_name) as Label).text


func _button(dialog: LoadFailureDialog, node_name: String) -> Button:
	return dialog.get_node("%" + node_name) as Button


func test_it_is_hidden_before_the_game_is_loaded() -> void:
	var dialog := _build_dialog()

	assert_false(dialog.visible)


func test_it_is_hidden_while_the_game_runs() -> void:
	var dialog := _build_dialog()

	start_game_with(new_character_with_inventory({}))

	assert_false(dialog.visible)


func test_it_appears_when_the_save_cannot_be_loaded() -> void:
	var dialog := _build_dialog()

	_fail_to_load()

	assert_true(dialog.visible)


func test_a_dialog_built_after_the_failure_is_shown_at_once() -> void:
	_fail_to_load()

	var dialog := _build_dialog()

	assert_true(dialog.visible)


func test_it_explains_what_happened_and_what_each_button_does() -> void:
	var dialog := _build_dialog()

	_fail_to_load()

	var explanation := _label_text(dialog, "ExplanationLabel")
	assert_string_contains(explanation, "nicht geladen")
	assert_string_contains(explanation, "Neu anfangen")
	assert_string_contains(explanation, "savegame.corrupt-")
	assert_string_contains(explanation, "gesichert")
	assert_string_contains(explanation, "Beenden")
	assert_string_contains(explanation, "nichts verändert")


func test_it_shows_the_error_code_the_file_path_and_the_message_in_small_text() -> void:
	var dialog := _build_dialog()
	repository.location = "C:/Users/test/savegame.json"

	_fail_to_load(ErrorCodes.SAVE_INVALID_STRUCTURE, "Das Feld skills fehlt.")

	var details := _label_text(dialog, "DetailsLabel")
	assert_string_contains(details, "SAVE_INVALID_STRUCTURE")
	assert_string_contains(details, "C:/Users/test/savegame.json")
	assert_string_contains(details, "Das Feld skills fehlt.")
	assert_eq((dialog.get_node("%DetailsLabel") as Label).theme_type_variation, &"DimLabel")


func test_the_buttons_have_german_labels() -> void:
	var dialog := _build_dialog()

	assert_eq(_button(dialog, "StartOverButton").text, "Neu anfangen")
	assert_eq(_button(dialog, "QuitButton").text, "Beenden")


func test_start_over_sets_the_file_aside_and_begins_a_new_character() -> void:
	var dialog := _build_dialog()
	_fail_to_load()

	_button(dialog, "StartOverButton").pressed.emit()

	assert_eq(repository.set_aside_times.size(), 1, "die beschädigte Datei wird gesichert")
	assert_eq(GameState.load_state, GameState.LoadState.LOADED)
	assert_true(GameState.has_game())
	assert_eq(repository.saved_documents.size(), 1, "der neue Charakter ist geschrieben")


func test_the_dialog_goes_away_after_starting_over() -> void:
	var dialog := _build_dialog()
	_fail_to_load()

	_button(dialog, "StartOverButton").pressed.emit()

	assert_false(dialog.visible)


func test_a_failure_while_setting_the_file_aside_keeps_the_dialog_and_says_why() -> void:
	var dialog := _build_dialog()
	_fail_to_load()
	repository.set_aside_outcome = Outcome.failure(ErrorCodes.SAVE_WRITE_FAILED, "gesperrt")

	_button(dialog, "StartOverButton").pressed.emit()
	assert_push_error("SAVE_WRITE_FAILED")

	assert_true(dialog.visible)
	assert_eq(GameState.load_state, GameState.LoadState.LOAD_FAILED)
	assert_string_contains(_label_text(dialog, "ErrorLabel"), "gesperrt")
	assert_true((dialog.get_node("%ErrorLabel") as Label).visible)
	assert_eq(repository.saved_documents.size(), 0, "nichts überschrieben")


func test_the_error_line_is_hidden_until_something_goes_wrong() -> void:
	var dialog := _build_dialog()

	_fail_to_load()

	assert_false((dialog.get_node("%ErrorLabel") as Label).visible)


func test_quit_reports_to_the_main_scene_and_touches_nothing() -> void:
	var dialog := _build_dialog()
	_fail_to_load()

	_button(dialog, "QuitButton").pressed.emit()

	assert_signal_emitted(dialog, "quit_chosen")
	assert_eq(repository.set_aside_times.size(), 0)
	assert_eq(repository.saved_documents.size(), 0)
	assert_eq(GameState.load_state, GameState.LoadState.LOAD_FAILED)


func test_the_dialog_zooms_in_when_it_appears() -> void:
	# PRD UI-Überarbeitung 5.6 (Etappe 10): wie `UiModal`.
	var dialog := _build_dialog()

	_fail_to_load()

	assert_true(dialog.visible)
	assert_lt((dialog.get_node("%Dialog") as Control).scale.x, 1.0)
