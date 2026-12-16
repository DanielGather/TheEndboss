extends MainTestCase

# Neu, ohne TS-Vorlage (Phase 7a): Die Boss-Auswahl (Navigationseintrag "Boss") bittet mit
# `fullscreen_scene_requested` um die Arena, die die Hauptszene im ganzen Fenster öffnet. Die
# Hauptszene blendet dafür das Spiel-Layout aus; Esc in der Arena (`exit_requested`) bringt es
# zurück, danach ist wieder die Boss-Auswahl zu sehen. Die Arena selbst: test_boss_arena.gd.
# Navigation und Panels: test_main.gd und test_main_panels.gd; die Auswahl:
# test_boss_select_panel.gd.


func _boss_button(main: MainScreen) -> Button:
	for button in nav_buttons(main):
		if button.text == "Boss":
			return button
	fail_test("Kein Navigationsknopf Boss")
	return null


func _open_arena(main: MainScreen) -> BossArena:
	_boss_button(main).pressed.emit()
	boss_fight_button(main).pressed.emit()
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


func test_the_fight_button_of_the_selection_opens_the_arena() -> void:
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


func test_escape_after_the_fight_in_the_arena_returns_to_the_menu() -> void:
	# Im laufenden Kampf pausiert Esc (test_boss_arena_pause.gd), erst danach schließt es.
	var main := build_main()
	var arena := _open_arena(main)
	arena.get_player_vitals().take_damage(arena.get_player_vitals().max_hp)
	arena.run_frame_with_aim(0.016, Vector2.ZERO)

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


func test_after_closing_the_arena_the_boss_selection_is_still_chosen() -> void:
	var main := build_main()
	nav_buttons(main)[1].pressed.emit()

	var arena := _open_arena(main)
	arena.exit_requested.emit()

	assert_true(_boss_button(main).toggle_mode, "der Boss ist ein Panel mit Auswahl")
	assert_true(main.get_panel(FeatureFlags.Feature.BOSS) is BossSelectPanel)
	assert_true(
		main.get_panel(FeatureFlags.Feature.BOSS).visible, "die Auswahl war gewählt und bleibt es"
	)
	assert_eq(visible_panel_count(main), 1)


func test_a_second_press_does_not_open_a_second_arena() -> void:
	var main := build_main()
	_open_arena(main)

	boss_fight_button(main).pressed.emit()

	assert_eq(main.find_children("*", "BossArena", true, false).size(), 1)


func test_the_arena_can_be_opened_again_after_closing() -> void:
	var main := build_main()
	var first_arena := _open_arena(main)
	first_arena.exit_requested.emit()

	var second_arena := _open_arena(main)

	assert_not_null(second_arena)
	assert_ne(second_arena, first_arena)
	assert_false(_game_layout(main).visible)


# Wiederholen (Phase 7d): Der Knopf des Ergebnis-Bildschirms meldet `restart_requested`; die
# Hauptszene ersetzt die Arena durch eine neue Instanz desselben Eintrags. So beginnt alles frisch
# (Figur, Boss, Feuerbälle, Abklingzeiten), ohne dass sich die Arena Stück für Stück zurücksetzt.


func _arenas(main: MainScreen) -> Array[Node]:
	return main.find_children("*", "BossArena", true, false)


func test_a_restart_replaces_the_arena_by_a_new_one() -> void:
	var main := build_main()
	var first_arena := _open_arena(main)

	first_arena.restart_requested.emit()

	var arenas := _arenas(main)
	assert_eq(arenas.size(), 1, "genau eine Arena")
	assert_ne(arenas[0], first_arena)
	assert_false(first_arena.is_inside_tree())


func test_the_menu_stays_hidden_during_a_restart() -> void:
	var main := build_main()
	var first_arena := _open_arena(main)

	first_arena.restart_requested.emit()

	assert_false(_game_layout(main).visible)


func test_the_new_arena_starts_a_fresh_fight() -> void:
	var main := build_main()
	var first_arena := _open_arena(main)
	first_arena.get_boss().take_damage(first_arena.get_boss().get_max_hp())
	first_arena.run_frame_with_aim(0.016, Vector2(900.0, 300.0))
	assert_eq(first_arena.get_encounter().get_phase(), BossEncounter.Phase.VICTORY)

	first_arena.restart_requested.emit()

	var new_arena := _arenas(main)[0] as BossArena
	assert_eq(new_arena.get_encounter().get_phase(), BossEncounter.Phase.RUNNING)
	assert_eq(new_arena.get_boss().get_hp_fraction(), 1.0)
	assert_eq((new_arena.get_node("%Player") as PlayerCharacter).position, Vector2(900.0, 893.0))


func test_a_restart_asked_twice_in_one_frame_restarts_once() -> void:
	var main := build_main()
	var first_arena := _open_arena(main)

	first_arena.restart_requested.emit()
	var second_arena := _arenas(main)[0]
	first_arena.restart_requested.emit()

	assert_eq(_arenas(main).size(), 1)
	assert_same(_arenas(main)[0], second_arena, "die alte Arena ersetzt die neue nicht noch einmal")


func test_a_restart_from_an_arena_that_was_closed_opens_nothing() -> void:
	var main := build_main()
	var first_arena := _open_arena(main)
	first_arena.exit_requested.emit()

	first_arena.restart_requested.emit()

	assert_eq(_arenas(main).size(), 0)
	assert_true(_game_layout(main).visible)


func test_a_closed_arena_asking_to_leave_does_not_close_its_successor() -> void:
	var main := build_main()
	var first_arena := _open_arena(main)
	first_arena.restart_requested.emit()

	first_arena.exit_requested.emit()

	assert_eq(_arenas(main).size(), 1, "die neue Arena bleibt offen")
	assert_false(_game_layout(main).visible)


func test_leaving_closes_the_new_arena_and_shows_the_menu() -> void:
	var main := build_main()
	var first_arena := _open_arena(main)
	first_arena.restart_requested.emit()
	var new_arena := _arenas(main)[0] as BossArena

	new_arena.exit_requested.emit()

	assert_eq(_arenas(main).size(), 0)
	assert_true(_game_layout(main).visible)


func test_the_old_arena_is_freed_after_a_restart() -> void:
	var main := build_main()
	var first_arena := _open_arena(main)

	first_arena.restart_requested.emit()
	await wait_process_frames(1)

	assert_false(is_instance_valid(first_arena))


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
	# Seit der Seitenleiste (UI-Überarbeitung, Etappe 4) steht der Boss als erster Eintrag oben in
	# der Gruppe "Kampf" und ist beim Start gewählt.
	var main := build_main()

	assert_true(nav_buttons(main)[0].button_pressed)
	assert_eq(nav_buttons(main)[0], _boss_button(main))
	assert_true(main.get_panel(FeatureFlags.Feature.BOSS).visible)


func test_a_wish_for_the_talents_closes_the_arena_and_shows_the_talents() -> void:
	var main := build_main()
	var arena := _open_arena(main)

	arena.feature_requested.emit(FeatureFlags.Feature.TALENTS)

	assert_true(_game_layout(main).visible)
	assert_false(arena.is_inside_tree())
	var talents_button := (
		nav_buttons(main).filter(func(button: Button) -> bool: return button.text == "Talente")[0]
		as Button
	)
	assert_true(talents_button.button_pressed)
	var talents_panels := panels(main).filter(
		func(panel: Node) -> bool: return panel is TalentsScreen
	)
	assert_true((talents_panels[0] as Control).visible)
	assert_eq(visible_panel_count(main), 1)
