extends MainTestCase

# Portiert aus App.tsx und featureRegistry.ts (TheIdle), ohne TS-Test (die Referenz hat keinen
# dafür): die Hauptszene mit der Navigation (ein Eintrag je eingeschaltetem Feature, das erste ist
# gewählt), dem Panel des gewählten Features und dem Loot-Fenster. Welches Panel zu welchem
# Feature gehört: test_main_panels.gd. Neu (Beschlüsse 33 und 34): Die Hauptszene startet das
# Spiel; bei einem Ladefehler ist nur der Dialog zu sehen, und "Beenden" schließt das Spiel.
# Der Ablauf Erz -> Barren: test_main_smoke.gd.


func test_the_navigation_has_one_button_per_feature_in_the_order_of_the_flags() -> void:
	var main := build_main()

	var labels: Array[String] = []
	for button in nav_buttons(main):
		labels.append(button.text)
	assert_eq(
		labels,
		(
			[
				"Schmelze",
				"Schmiede",
				"Juwelier",
				"Boss",
				"Dungeon",
				"Charakter",
				"Profil",
				"Talente",
				"Passivbaum"
			]
			as Array[String]
		)
	)


func test_the_first_feature_is_chosen_at_the_start() -> void:
	var main := build_main()

	assert_true(nav_buttons(main)[0].button_pressed)
	assert_true(panels(main)[0].visible)
	assert_eq(visible_panel_count(main), 1)


func test_a_click_on_the_navigation_shows_that_feature_and_hides_the_other() -> void:
	var main := build_main()

	nav_buttons(main)[1].pressed.emit()

	assert_false(panels(main)[0].visible)
	assert_true(panels(main)[1].visible)
	assert_eq(visible_panel_count(main), 1)


func test_switching_back_shows_the_smelting_panel_again() -> void:
	var main := build_main()
	nav_buttons(main)[1].pressed.emit()

	nav_buttons(main)[0].pressed.emit()

	assert_true(panels(main)[0].visible)
	assert_false(panels(main)[1].visible)


func test_a_feature_that_is_switched_off_is_not_in_the_navigation() -> void:
	# Die geladene feature_flags.tres ist geteilt und wird nie verändert (PATTERNS 9): Der Inhalt
	# bekommt eigene Flags.
	var flags_without_dungeon := FeatureFlags.new()
	flags_without_dungeon.stations_in_inventory = false
	flags_without_dungeon.dungeon = false
	var content_without_dungeon := game_content.duplicate() as GameContent
	content_without_dungeon.feature_flags = flags_without_dungeon
	GameState.setup(content_without_dungeon, SaveService)

	var main := build_main()

	var labels: Array[String] = []
	for button in nav_buttons(main):
		labels.append(button.text)
	assert_eq(
		labels,
		(
			[
				"Schmelze",
				"Schmiede",
				"Juwelier",
				"Boss",
				"Charakter",
				"Profil",
				"Talente",
				"Passivbaum"
			]
			as Array[String]
		)
	)
	assert_eq(panels(main).size(), 7, "der Passivbaum ist ein Vollbild, kein Panel")


func test_the_loot_panel_is_gone_because_material_lives_in_the_containers() -> void:
	var main := build_main()

	assert_null(main.find_child("LootPanel", true, false))


func test_the_debug_item_giver_is_there_in_a_debug_build() -> void:
	var main := build_main()

	assert_not_null(main.find_child("DebugItemGiver", true, false))


# Seitenspalte (Loot und Debug-Geber): Das Charakter-Fenster stellt Raster, Lager und Verbessern-
# Fenster nebeneinander und braucht die ganze Breite; dort ist die Spalte ausgeblendet.


func _press_navigation_button(main: MainScreen, label: String) -> void:
	for button in nav_buttons(main):
		if button.text == label:
			button.pressed.emit()
			return
	fail_test('Kein Navigationsknopf "%s"' % label)


func _side_column(main: MainScreen) -> Control:
	return main.get_node("%SideColumn") as Control


func test_the_side_column_is_visible_in_the_first_feature() -> void:
	var main := build_main()

	assert_true(_side_column(main).visible)


func test_the_character_screen_hides_the_side_column() -> void:
	var main := build_main()

	_press_navigation_button(main, "Charakter")

	assert_false(_side_column(main).visible)


func test_leaving_the_character_screen_shows_the_side_column_again() -> void:
	var main := build_main()
	_press_navigation_button(main, "Charakter")

	_press_navigation_button(main, "Schmiede")

	assert_true(_side_column(main).visible)


func test_the_side_column_stays_for_every_panel_that_does_not_need_the_width() -> void:
	var main := build_main()

	for button in nav_buttons(main):
		button.pressed.emit()
		var needs_width := (
			button.text in ["Charakter", "Dungeon", "Juwelier", "Talente", "Passivbaum"]
		)
		assert_eq(_side_column(main).visible, not needs_width, button.text)


# Darstellung und Vollbild


func test_the_interface_is_filtered_linearly_so_text_stays_even_at_any_scale() -> void:
	var main := build_main()

	assert_eq(main.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR)


func test_the_toggle_fullscreen_action_switches_the_display() -> void:
	var fake_display := FakeDisplayAdapter.new()
	var main := MainScene.instantiate() as MainScreen
	main.display_adapter = fake_display
	add_child_autofree(main)
	var toggle_event := InputEventAction.new()
	toggle_event.action = "toggle_fullscreen"
	toggle_event.pressed = true

	main._unhandled_input(toggle_event)

	assert_eq(fake_display.toggle_count, 1)


func test_another_input_does_not_switch_the_display() -> void:
	var fake_display := FakeDisplayAdapter.new()
	var main := MainScene.instantiate() as MainScreen
	main.display_adapter = fake_display
	add_child_autofree(main)
	var other_event := InputEventAction.new()
	other_event.action = "ui_accept"
	other_event.pressed = true

	main._unhandled_input(other_event)

	assert_eq(fake_display.toggle_count, 0)


# Laden und Ladefehler


func test_the_game_is_visible_once_it_is_loaded() -> void:
	var main := build_main()

	assert_true((main.get_node("%GameLayout") as Control).visible)
	assert_false((main.get_node("%LoadFailureDialog") as Control).visible)


func test_after_a_load_failure_only_the_dialog_is_visible() -> void:
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")

	var main := build_main()
	assert_push_error("SAVE_FILE_CORRUPT")

	assert_false((main.get_node("%GameLayout") as Control).visible)
	assert_true((main.get_node("%LoadFailureDialog") as Control).visible)


func test_after_starting_over_the_game_replaces_the_dialog() -> void:
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")
	var main := build_main()
	assert_push_error("SAVE_FILE_CORRUPT")
	var dialog := main.get_node("%LoadFailureDialog")

	(dialog.get_node("%StartOverButton") as Button).pressed.emit()

	assert_true((main.get_node("%GameLayout") as Control).visible)
	assert_false((dialog as Control).visible)
	assert_eq(repository.set_aside_times.size(), 1)


func test_the_quit_button_of_the_dialog_is_wired_to_the_main_scene() -> void:
	var main := build_main()
	var dialog := main.get_node("%LoadFailureDialog") as LoadFailureDialog

	# `get_tree().quit()` selbst lässt sich im Test nicht ausführen; geprüft wird die Verbindung.
	var connections := dialog.quit_chosen.get_connections()
	assert_eq(connections.size(), 1)
	assert_eq((connections[0]["callable"] as Callable).get_object(), main)


func test_nothing_is_saved_while_the_dialog_is_open() -> void:
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")
	build_main()
	assert_push_error("SAVE_FILE_CORRUPT")

	GameState.reset_progress()

	assert_eq(repository.saved_documents.size(), 0)
	assert_eq(repository.set_aside_times.size(), 0)
