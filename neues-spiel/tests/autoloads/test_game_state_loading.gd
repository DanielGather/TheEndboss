extends GameStateTestCase

# Neu, ohne TS-Vorlage: In TheIdle ist `gameStore.ts` ein zustand-Store mit `initialize`,
# `isLoading` und `loadError`. Hier hat der `GameState` (Autoload) drei Zustände: `NOT_LOADED`,
# `LOADED` und `LOAD_FAILED` (er wartet auf die Entscheidung des Spielers, Beschluss 29). Diese
# Datei: Laden, Ladefehler und die Entscheidung "Neu anfangen". Die Aktionen stehen in
# test_game_state_crafting.gd, test_game_state_items.gd und test_game_state_runs.gd.
#
# Der Autoload lädt den Spielstand nicht von selbst (sonst würden Testläufe den echten Spielstand
# berühren), sondern mit `start()` aus der Hauptszene (Phase 5b); diese Tests rufen `load_game()`.


func _damaged_file_outcome() -> Outcome:
	return Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")


func test_before_loading_there_is_no_game() -> void:
	assert_eq(game_state.load_state, GameStateScript.LoadState.NOT_LOADED)
	assert_false(game_state.has_game())
	assert_null(game_state.save_data)
	assert_null(game_state.load_failure)


func test_loading_a_save_makes_the_game_available() -> void:
	repository.load_outcome = LoadedSave.create(SaveFixture.rich_save())
	watch_signals(game_state)

	game_state.load_game()

	assert_eq(game_state.load_state, GameStateScript.LoadState.LOADED)
	assert_true(game_state.has_game())
	assert_eq(game_state.save_data.to_dict(), SaveFixture.rich_save().to_dict())
	assert_signal_emitted_with_parameters(
		game_state, "load_state_changed", [GameStateScript.LoadState.LOADED]
	)


func test_a_missing_file_gives_a_new_character_with_the_starter_items() -> void:
	game_state.load_game()

	assert_true(game_state.has_game())
	assert_eq(game_state.save_data.to_dict(), SaveData.create_new(game_content).to_dict())
	assert_eq(game_state.save_data.storage_grid.size(), 3)


func test_loading_writes_nothing() -> void:
	game_state.load_game()

	assert_eq(repository.saved_documents.size(), 0)


func test_loading_announces_everything_so_that_a_view_can_fill_itself() -> void:
	watch_signals(game_state)

	game_state.load_game()

	assert_signal_emitted(game_state, "stats_changed")
	assert_signal_emitted(game_state, "inventory_changed")
	assert_signal_emitted(game_state, "grid_changed")
	assert_signal_emitted(game_state, "item_upgrades_changed")
	assert_signal_emitted(game_state, "account_stats_changed")
	assert_signal_emit_count(game_state, "skill_changed", Skills.SkillType.size())


func test_the_events_start_empty() -> void:
	game_state.load_game()

	assert_eq(game_state.events.size(), 0)


func test_the_game_state_has_no_process_loop_and_no_timer() -> void:
	assert_false(game_state.is_processing())
	assert_false(game_state.is_physics_processing())
	assert_eq(game_state.get_child_count(), 0, "kein Timer-Kind")


# Ladefehler (Beschluss 29)


func test_a_load_failure_waits_for_the_decision_of_the_player() -> void:
	repository.load_outcome = _damaged_file_outcome()
	watch_signals(game_state)

	game_state.load_game()

	assert_eq(game_state.load_state, GameStateScript.LoadState.LOAD_FAILED)
	assert_false(game_state.has_game())
	assert_null(game_state.save_data)
	assert_eq(game_state.load_failure.code, ErrorCodes.SAVE_FILE_CORRUPT)
	assert_signal_emitted_with_parameters(
		game_state, "load_state_changed", [GameStateScript.LoadState.LOAD_FAILED]
	)
	assert_push_error("SAVE_FILE_CORRUPT")


func test_a_load_failure_is_logged_with_the_code_but_not_with_the_content() -> void:
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_READ_FAILED, "Zugriff verweigert")

	game_state.load_game()

	assert_push_error("SAVE_READ_FAILED")


func test_a_load_failure_after_a_loaded_game_drops_the_old_state() -> void:
	game_state.load_game()
	assert_true(game_state.has_game())
	repository.load_outcome = _damaged_file_outcome()

	game_state.load_game()

	assert_false(game_state.has_game())
	assert_null(game_state.save_data, "kein veralteter Stand neben dem Ladefehler")
	assert_push_error("SAVE_FILE_CORRUPT")


func test_nothing_is_saved_after_a_load_failure_until_the_player_decides() -> void:
	repository.load_outcome = _damaged_file_outcome()
	game_state.load_game()
	assert_push_error("SAVE_FILE_CORRUPT")

	save_service._notification(NOTIFICATION_WM_CLOSE_REQUEST)
	save_service._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)

	assert_eq(repository.saved_documents.size(), 0)
	assert_eq(repository.set_aside_times.size(), 0, "und die Datei wird nicht angefasst")


func test_every_action_is_refused_while_no_game_is_loaded() -> void:
	var loot: Dictionary[String, int] = {"raw_ore_copper": 3}
	var move := GridMove.create("x", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0))
	var outcomes: Array[Outcome] = [
		game_state.craft_smelting_recipe("smelt_ingot_copper"),
		game_state.craft_jewelcrafting_recipe("craft_copper_setting_frame"),
		game_state.upgrade_item("crafted-0"),
		game_state.move_grid_item(move),
		game_state.claim_boss_loot("warlock", "warlock_helm"),
		game_state.record_combat_totals(CombatRunTotals.create(10.0, 1)),
		game_state.collect_dungeon_loot(loot),
		game_state.reset_progress(),
	]

	for outcome in outcomes:
		assert_false(outcome.is_ok)
		assert_eq(outcome.code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_eq(repository.saved_documents.size(), 0)


func test_starting_anew_sets_the_file_aside_and_begins_a_new_character() -> void:
	repository.load_outcome = _damaged_file_outcome()
	game_state.load_game()
	assert_push_error("SAVE_FILE_CORRUPT")
	watch_signals(game_state)

	var outcome := game_state.start_new_character_after_load_failure()

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(repository.set_aside_times.size(), 1)
	assert_eq(game_state.load_state, GameStateScript.LoadState.LOADED)
	assert_null(game_state.load_failure)
	assert_eq(game_state.save_data.to_dict(), SaveData.create_new(game_content).to_dict())
	assert_signal_emitted_with_parameters(
		game_state, "load_state_changed", [GameStateScript.LoadState.LOADED]
	)
	assert_signal_emitted(game_state, "inventory_changed")


func test_starting_anew_writes_the_new_character_and_saving_works_again() -> void:
	repository.load_outcome = _damaged_file_outcome()
	game_state.load_game()
	assert_push_error("SAVE_FILE_CORRUPT")

	game_state.start_new_character_after_load_failure()
	repository.saved_documents.clear()
	game_state.collect_dungeon_loot({"raw_ore_copper": 3})

	assert_eq(repository.saved_documents.size(), 1)


func test_starting_anew_uses_the_current_time_for_the_set_aside_name() -> void:
	repository.load_outcome = _damaged_file_outcome()
	game_state.load_game()
	assert_push_error("SAVE_FILE_CORRUPT")
	var before := int(Time.get_unix_time_from_system())

	game_state.start_new_character_after_load_failure()

	var after := int(Time.get_unix_time_from_system())
	assert_between(repository.set_aside_times[0], before, after)


func test_if_the_file_cannot_be_set_aside_the_game_stays_in_the_load_failure() -> void:
	repository.load_outcome = _damaged_file_outcome()
	repository.set_aside_outcome = Outcome.failure(ErrorCodes.SAVE_WRITE_FAILED, "gesperrt")
	game_state.load_game()
	assert_push_error("SAVE_FILE_CORRUPT")

	var outcome := game_state.start_new_character_after_load_failure()

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_WRITE_FAILED)
	assert_eq(game_state.load_state, GameStateScript.LoadState.LOAD_FAILED)
	assert_eq(repository.saved_documents.size(), 0)
	assert_push_error("SAVE_WRITE_FAILED")


func test_starting_anew_is_refused_without_a_load_failure() -> void:
	game_state.load_game()

	var outcome := game_state.start_new_character_after_load_failure()

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_NO_LOAD_FAILURE)
	assert_eq(repository.set_aside_times.size(), 0)
	assert_eq(repository.saved_documents.size(), 0)


# Start (Hauptszene) und Inhalt


func test_start_loads_through_the_save_service_it_was_given() -> void:
	game_state.start()

	assert_eq(repository.load_count, 1)
	assert_true(game_state.has_game())


func test_content_problems_are_logged_loudly_one_by_one() -> void:
	var broken_content := ContentFixture.build_content()
	broken_content.items[2].icon_ref = ""
	broken_content.smelting_recipes[0].output_quantity = 0

	var problem_count := game_state.report_content_problems(broken_content)

	assert_eq(problem_count, 2)
	assert_push_error("gear_head")
	assert_push_error("smelt_ingot_copper")


func test_valid_content_logs_nothing() -> void:
	assert_eq(game_state.report_content_problems(game_content), 0)
