extends GutTest

# Neu (die Referenz hat kein Pausenmenü): der Baustein, den Boss-Kampf und Dungeon teilen. Er zeigt
# die Texte der Config, meldet "Weiterspielen" und "Aufgeben" und läuft nur in der Pause. Wie die
# Läufe ihn benutzen, prüfen `test_boss_arena_pause.gd` und `test_dungeon_world_pause.gd`.

const PauseMenuScene = preload("res://src/ui/pause_menu.tscn")


func _build_menu() -> PauseMenu:
	var menu := PauseMenuScene.instantiate() as PauseMenu
	add_child_autofree(menu)
	return menu


func _escape() -> InputEventAction:
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	return escape


func test_the_menu_starts_hidden_and_runs_only_while_paused() -> void:
	var menu := _build_menu()

	assert_false(menu.visible)
	assert_eq(menu.process_mode, Node.PROCESS_MODE_WHEN_PAUSED)


func test_the_texts_come_from_the_config() -> void:
	var menu := _build_menu()

	assert_eq((menu.get_node("%ResumeButton") as Button).text, menu.ui_config.resume_button)
	assert_eq((menu.get_node("%ForfeitButton") as Button).text, menu.ui_config.forfeit_button)
	assert_eq((menu.get_node("%Panel") as TitledPanel).title, menu.ui_config.pause_title)


func test_open_shows_the_menu_and_focuses_resume() -> void:
	var menu := _build_menu()

	menu.open()

	assert_true(menu.visible)
	assert_true((menu.get_node("%ResumeButton") as Button).has_focus())


func test_close_hides_the_menu() -> void:
	var menu := _build_menu()
	menu.open()

	menu.close()

	assert_false(menu.visible)


func test_the_buttons_report_the_wishes() -> void:
	var menu := _build_menu()
	menu.open()
	watch_signals(menu)

	(menu.get_node("%ResumeButton") as Button).pressed.emit()
	(menu.get_node("%ForfeitButton") as Button).pressed.emit()

	assert_signal_emit_count(menu, "resume_requested", 1)
	assert_signal_emit_count(menu, "forfeit_requested", 1)


func test_escape_in_the_open_menu_resumes() -> void:
	var menu := _build_menu()
	menu.open()
	watch_signals(menu)

	menu._unhandled_input(_escape())

	assert_signal_emit_count(menu, "resume_requested", 1)


func test_escape_while_hidden_does_nothing() -> void:
	var menu := _build_menu()
	watch_signals(menu)

	menu._unhandled_input(_escape())

	assert_signal_not_emitted(menu, "resume_requested")


func test_the_settings_button_opens_the_settings_window() -> void:
	var menu := _build_menu()
	var window := menu.get_node("%SettingsWindow") as SettingsWindow
	var button := menu.get_node("%SettingsButton") as Button

	assert_eq(button.text, window.ui_config.pause_menu_button)
	assert_false(window.is_open())

	button.pressed.emit()

	assert_true(window.is_open())


func test_escape_closes_only_the_settings_window_not_the_menu() -> void:
	var menu := _build_menu()
	menu.open()
	(menu.get_node("%SettingsButton") as Button).pressed.emit()
	watch_signals(menu)

	menu._unhandled_input(_escape())

	assert_signal_not_emitted(menu, "resume_requested")


func test_escape_resumes_as_soon_as_the_settings_window_is_closed() -> void:
	# Das Einstellungen-Fenster blendet nach dem Schließen noch kurz aus (PRD UI-Überarbeitung,
	# Etappe 3); Esc gilt dann schon wieder dem Menü.
	var menu := _build_menu()
	menu.open()
	var window := menu.get_node("%SettingsWindow") as SettingsWindow
	window.open()
	window.close()
	watch_signals(menu)

	menu._unhandled_input(_escape())

	assert_signal_emitted(menu, "resume_requested")


func test_without_a_meter_there_is_no_damage_button() -> void:
	# PRD Damage-Meter A7 (Etappe 8): Den Knopf gibt es nur, wenn der Lauf ein Zählwerk hat.
	var menu := _build_menu()

	menu.open()

	assert_false((menu.get_node("%DamageReportButton") as Button).visible)


func test_the_menu_has_the_window_frame_and_zooms_in() -> void:
	# PRD UI-Überarbeitung 5.7 (Etappe 11): Pausenmenü im Look von `UiModal`.
	InterfaceService.setup(InterfaceService.interface_config)
	var menu := _build_menu()
	var panel := menu.get_node("%Panel") as Control

	menu.open()

	assert_eq(panel.theme_type_variation, &"ModalPanel")
	assert_lt(panel.scale.x, 1.0)
