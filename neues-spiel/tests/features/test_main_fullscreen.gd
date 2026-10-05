extends MainTestCase

# Neu, ohne TS-Vorlage (Phase 7a): Der Navigationseintrag "Boss" öffnet die Arena im ganzen Fenster
# statt eines Panels (`FeatureEntry.fullscreen_scene`). Die Hauptszene blendet dafür das Spiel-
# Layout aus; Esc in der Arena (`exit_requested`) bringt es zurück. Der Knopf schaltet nicht um
# (kein Toggle, keine Gruppe): Danach ist wieder das Feature gewählt, das es vorher war. Die Arena
# selbst: test_boss_arena.gd. Navigation und Panels: test_main.gd und test_main_panels.gd.


func _boss_button(main: MainScreen) -> Button:
	for button in nav_buttons(main):
		if button.text == "Boss":
			return button
	fail_test("Kein Navigationsknopf Boss")
	return null


func _open_arena(main: MainScreen) -> BossArena:
	_boss_button(main).pressed.emit()
	var arenas := main.find_children("*", "BossArena", true, false)
	if arenas.is_empty():
		return null
	return arenas[0] as BossArena


func _escape_event() -> InputEventAction:
	var escape_event := InputEventAction.new()
	escape_event.action = &"ui_cancel"
	escape_event.pressed = true
	return escape_event


func _game_layout(main: MainScreen) -> Control:
	return main.get_node("%GameLayout") as Control


func test_the_boss_button_opens_the_arena() -> void:
	var main := build_main()

	var arena := _open_arena(main)

	assert_not_null(arena, "keine Arena in der Hauptszene")
	assert_true(arena.is_inside_tree())


func test_the_arena_replaces_the_menu_while_it_is_open() -> void:
	var main := build_main()

	_open_arena(main)

	assert_false(_game_layout(main).visible)


func test_closing_the_arena_shows_the_menu_again() -> void:
	var main := build_main()
	var arena := _open_arena(main)

	arena.exit_requested.emit()

	assert_true(_game_layout(main).visible)
	assert_false(arena.is_inside_tree())


func test_escape_in_the_arena_returns_to_the_menu() -> void:
	var main := build_main()
	var arena := _open_arena(main)

	arena._unhandled_input(_escape_event())

	assert_true(_game_layout(main).visible)
	assert_eq(main.find_children("*", "BossArena", true, false).size(), 0)


func test_asking_twice_to_close_closes_once_and_does_no_harm() -> void:
	# Ein zweites Esc im selben Bild erreicht die Arena, bevor sie freigegeben ist.
	var main := build_main()
	var arena := _open_arena(main)

	arena.exit_requested.emit()
	arena.exit_requested.emit()

	assert_true(_game_layout(main).visible)
	assert_eq(main.find_children("*", "BossArena", true, false).size(), 0)


func test_a_closed_arena_is_freed() -> void:
	var main := build_main()
	var arena := _open_arena(main)

	arena.exit_requested.emit()
	await wait_process_frames(1)

	assert_false(is_instance_valid(arena))


func test_the_boss_button_is_no_toggle_and_the_chosen_feature_stays() -> void:
	var main := build_main()
	nav_buttons(main)[1].pressed.emit()

	var arena := _open_arena(main)
	arena.exit_requested.emit()

	assert_false(_boss_button(main).button_pressed)
	assert_false(_boss_button(main).toggle_mode)
	assert_true(panels(main)[1].visible, "die Schmiede war gewählt und bleibt es")
	assert_eq(visible_panel_count(main), 1)


func test_a_second_press_does_not_open_a_second_arena() -> void:
	var main := build_main()
	_open_arena(main)

	_boss_button(main).pressed.emit()

	assert_eq(main.find_children("*", "BossArena", true, false).size(), 1)


func test_the_arena_can_be_opened_again_after_closing() -> void:
	var main := build_main()
	var first_arena := _open_arena(main)
	first_arena.exit_requested.emit()

	var second_arena := _open_arena(main)

	assert_not_null(second_arena)
	assert_ne(second_arena, first_arena)
	assert_false(_game_layout(main).visible)


func test_the_fullscreen_switch_still_works_while_the_arena_is_open() -> void:
	var fake_display := FakeDisplayAdapter.new()
	var main := MainScene.instantiate() as MainScreen
	main.display_adapter = fake_display
	add_child_autofree(main)
	_open_arena(main)
	var toggle_event := InputEventAction.new()
	toggle_event.action = "toggle_fullscreen"
	toggle_event.pressed = true

	main._unhandled_input(toggle_event)

	assert_eq(fake_display.toggle_count, 1)


func test_the_first_feature_is_still_chosen_at_the_start() -> void:
	# Der Boss steht in der Mitte der Navigation, ist aber kein Panel: Gewählt ist die Schmelze.
	var main := build_main()

	assert_true(nav_buttons(main)[0].button_pressed)
	assert_false(_boss_button(main).button_pressed)
	assert_true(panels(main)[0].visible)
