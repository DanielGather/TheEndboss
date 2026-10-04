extends UiStateTestCase

# Portiert aus App.tsx und featureRegistry.ts (TheIdle), ohne TS-Test (die Referenz hat keinen
# dafür): die Hauptszene mit der Navigation (ein Eintrag je eingeschaltetem Feature, das erste ist
# gewählt), dem Panel des gewählten Features und dem Loot-Fenster. Belegt ist nur die Schmelze, die
# übrigen Features zeigen einen Platzhalter. Neu (Beschlüsse 33 und 34): Die Hauptszene startet das
# Spiel; bei einem Ladefehler ist nur der Dialog zu sehen, und "Beenden" schließt das Spiel.
# Der Ablauf Erz -> Barren: test_main_smoke.gd.

const MainScene = preload("res://src/features/main/main.tscn")


func _build_main() -> MainScreen:
	return add_child_autofree(MainScene.instantiate()) as MainScreen


func _nav_buttons(main: MainScreen) -> Array[Button]:
	var buttons: Array[Button] = []
	for button in main.get_node("%Navigation").get_children():
		buttons.append(button as Button)
	return buttons


func _panels(main: MainScreen) -> Array[Node]:
	return main.get_node("%PanelHost").get_children()


func _visible_panel_count(main: MainScreen) -> int:
	var visible_count := 0
	for panel in _panels(main):
		if (panel as Control).visible:
			visible_count += 1
	return visible_count


func test_the_navigation_has_one_button_per_feature_in_the_order_of_the_flags() -> void:
	var main := _build_main()

	var labels: Array[String] = []
	for button in _nav_buttons(main):
		labels.append(button.text)
	assert_eq(
		labels, ["Schmelze", "Schmiede", "Boss", "Dungeon", "Charakter", "Profil"] as Array[String]
	)


func test_the_first_feature_is_chosen_at_the_start() -> void:
	var main := _build_main()

	assert_true(_nav_buttons(main)[0].button_pressed)
	assert_true(_panels(main)[0].visible)
	assert_eq(_visible_panel_count(main), 1)


func test_the_first_panel_is_the_smelting_panel() -> void:
	var main := _build_main()

	assert_true(_panels(main)[0] is SmeltingPanel)


func test_the_second_panel_is_the_smithing_panel() -> void:
	var main := _build_main()

	assert_true(_panels(main)[1] is SmithingPanel)


func test_the_fifth_panel_is_the_character_screen() -> void:
	var main := _build_main()

	var character_screen := _panels(main)[4]
	assert_not_null(character_screen.find_child("StatList", true, false))
	assert_not_null(character_screen.find_child("GridHost", true, false))


func test_the_features_without_a_panel_show_the_placeholder() -> void:
	var main := _build_main()

	for panel_index: int in [2, 3, 5]:
		assert_true(_panels(main)[panel_index] is PlaceholderPanel, "Panel %d" % panel_index)


func test_a_click_on_the_navigation_shows_that_feature_and_hides_the_other() -> void:
	var main := _build_main()

	_nav_buttons(main)[1].pressed.emit()

	assert_false(_panels(main)[0].visible)
	assert_true(_panels(main)[1].visible)
	assert_eq(_visible_panel_count(main), 1)


func test_the_placeholder_names_the_feature_and_says_it_comes_later() -> void:
	var main := _build_main()

	_nav_buttons(main)[2].pressed.emit()

	var placeholder := _panels(main)[2] as PlaceholderPanel
	assert_true(placeholder.visible)
	var title := placeholder.get_node("%TitledPanel").get_node("%TitleLabel") as Label
	assert_eq(title.text, "BOSS")
	assert_eq((placeholder.get_node("%MessageLabel") as Label).text, "Kommt später.")


func test_switching_back_shows_the_smelting_panel_again() -> void:
	var main := _build_main()
	_nav_buttons(main)[1].pressed.emit()

	_nav_buttons(main)[0].pressed.emit()

	assert_true(_panels(main)[0].visible)
	assert_false(_panels(main)[1].visible)


func test_a_feature_that_is_switched_off_is_not_in_the_navigation() -> void:
	var content_without_dungeon := game_content.duplicate(true) as GameContent
	content_without_dungeon.feature_flags.dungeon = false
	GameState.setup(content_without_dungeon, SaveService)

	var main := _build_main()

	var labels: Array[String] = []
	for button in _nav_buttons(main):
		labels.append(button.text)
	assert_eq(labels, ["Schmelze", "Schmiede", "Boss", "Charakter", "Profil"] as Array[String])
	assert_eq(_panels(main).size(), 5)


func test_the_loot_panel_is_part_of_the_main_scene() -> void:
	var main := _build_main()

	assert_not_null(main.find_child("LootPanel", true, false))


func test_the_debug_item_giver_is_there_in_a_debug_build() -> void:
	var main := _build_main()

	assert_not_null(main.find_child("DebugItemGiver", true, false))


# Darstellung und Vollbild


func test_the_interface_is_filtered_linearly_so_text_stays_even_at_any_scale() -> void:
	var main := _build_main()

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
	var main := _build_main()

	assert_true((main.get_node("%GameLayout") as Control).visible)
	assert_false((main.get_node("%LoadFailureDialog") as Control).visible)


func test_after_a_load_failure_only_the_dialog_is_visible() -> void:
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")

	var main := _build_main()
	assert_push_error("SAVE_FILE_CORRUPT")

	assert_false((main.get_node("%GameLayout") as Control).visible)
	assert_true((main.get_node("%LoadFailureDialog") as Control).visible)


func test_after_starting_over_the_game_replaces_the_dialog() -> void:
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")
	var main := _build_main()
	assert_push_error("SAVE_FILE_CORRUPT")
	var dialog := main.get_node("%LoadFailureDialog")

	(dialog.get_node("%StartOverButton") as Button).pressed.emit()

	assert_true((main.get_node("%GameLayout") as Control).visible)
	assert_false((dialog as Control).visible)
	assert_eq(repository.set_aside_times.size(), 1)


func test_the_quit_button_of_the_dialog_is_wired_to_the_main_scene() -> void:
	var main := _build_main()
	var dialog := main.get_node("%LoadFailureDialog") as LoadFailureDialog

	# `get_tree().quit()` selbst lässt sich im Test nicht ausführen; geprüft wird die Verbindung.
	var connections := dialog.quit_chosen.get_connections()
	assert_eq(connections.size(), 1)
	assert_eq((connections[0]["callable"] as Callable).get_object(), main)


func test_nothing_is_saved_while_the_dialog_is_open() -> void:
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")
	_build_main()
	assert_push_error("SAVE_FILE_CORRUPT")

	GameState.reset_progress()

	assert_eq(repository.saved_documents.size(), 0)
	assert_eq(repository.set_aside_times.size(), 0)
