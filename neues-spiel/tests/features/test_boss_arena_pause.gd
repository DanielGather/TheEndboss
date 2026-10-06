extends ArenaEncounterTestCase

# Neu, ohne TS-Vorlage (die Referenz hat nur den Knopf "Aufgeben", `forfeit()`): Esc pausiert den
# laufenden Kampf und öffnet das Pausenmenü mit "Weiterspielen" und "Aufgeben". Aufgeben ist eine
# Niederlage (Tod, Ergebnis, Buchung); außerhalb des laufenden Kampfes schließt Esc wie zuvor.


func after_each() -> void:
	get_tree().paused = false


func _escape() -> InputEventAction:
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	return escape


func _menu_of(arena: BossArena) -> PauseMenu:
	return arena.get_node("%PauseMenu") as PauseMenu


func test_the_arena_uses_the_shared_pause_menu() -> void:
	var arena := build_arena_with_boss()

	assert_eq(_menu_of(arena).scene_file_path, "res://src/ui/pause_menu.tscn")


func test_the_menu_is_hidden_while_the_fight_runs() -> void:
	var arena := build_arena_with_boss()

	assert_false(_menu_of(arena).visible)
	assert_false(arena.is_paused())


func test_escape_in_the_fight_pauses_and_shows_the_menu_instead_of_closing() -> void:
	var arena := build_arena_with_boss()
	watch_signals(arena)

	arena._unhandled_input(_escape())

	assert_true(get_tree().paused)
	assert_true(_menu_of(arena).visible)
	assert_signal_not_emitted(arena, "exit_requested")


func test_the_menu_runs_while_paused_and_the_arena_does_not() -> void:
	var arena := build_arena_with_boss()

	arena.pause()

	assert_eq(_menu_of(arena).process_mode, Node.PROCESS_MODE_WHEN_PAUSED)
	assert_eq(arena.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_false(arena.can_process())


func test_resume_continues_the_fight() -> void:
	var arena := build_arena_with_boss()
	arena.pause()

	(_menu_of(arena).get_node("%ResumeButton") as Button).pressed.emit()

	assert_false(get_tree().paused)
	assert_false(_menu_of(arena).visible)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RUNNING)


func test_escape_in_the_menu_resumes() -> void:
	var arena := build_arena_with_boss()
	arena.pause()

	_menu_of(arena)._unhandled_input(_escape())

	assert_false(get_tree().paused)
	assert_false(_menu_of(arena).visible)


func test_forfeit_ends_the_fight_as_a_defeat_and_books_it() -> void:
	var arena := build_arena_with_boss()
	arena.pause()

	(_menu_of(arena).get_node("%ForfeitButton") as Button).pressed.emit()

	assert_false(get_tree().paused)
	assert_false(_menu_of(arena).visible)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.DEFEAT)
	assert_false(arena.get_player_vitals().is_alive())

	run_frames(arena, 76, AIM)

	assert_true(result_screen_of(arena).visible)
	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.DEFEAT)


func test_forfeit_without_a_pause_does_nothing() -> void:
	var arena := build_arena_with_boss()

	arena.forfeit()

	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RUNNING)


func test_pause_is_only_possible_in_the_running_fight() -> void:
	var arena := build_arena_with_boss()
	kill_the_player(arena)
	run_frames(arena, 1, AIM)

	arena.pause()

	assert_false(get_tree().paused)


func test_escape_after_the_decision_still_closes_the_arena() -> void:
	var arena := build_arena_with_boss()
	lose_and_wait(arena)
	watch_signals(arena)

	arena._unhandled_input(_escape())

	assert_false(get_tree().paused)
	assert_signal_emit_count(arena, "exit_requested", 1)


func test_leaving_the_tree_while_paused_lifts_the_pause() -> void:
	var arena := build_arena_with_boss()
	arena.pause()

	arena.get_parent().remove_child(arena)

	assert_false(get_tree().paused)
