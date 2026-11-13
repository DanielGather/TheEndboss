extends DungeonWorldTestCase

# Neu (die Referenz bucht in `onEnd` einmal, ohne Schutz gegen ein zweites Ende): Beute und
# Ergebnis werden genau einmal am Ende gebucht (`collect_dungeon_loot`, `record_combat_totals`).
# Doppeltes Buchen ist ausgeschlossen: Esc während des Todes, Aufgeben nach dem Tod, Esc, Frames
# und Aufgeben nach dem Ende buchen nichts mehr.


func _prepared_world() -> DungeonWorld:
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var world := build_world()
	world.get_run().collect_loot("raw_ore_copper", 3)
	world.get_run().record_kills(2)
	world.get_run().add_damage_dealt(17.0)
	return world


func _assert_booked_once() -> void:
	assert_eq(GameState.save_data.holdings.count_of("raw_ore_copper"), 3, "Beute einmal")
	assert_eq(GameState.save_data.account_stats.dungeon_kill_count, 2, "Kills einmal")
	assert_eq(GameState.save_data.account_stats.total_damage_dealt, 17.0, "Schaden einmal")


func test_the_death_books_once_after_its_delay_and_not_before() -> void:
	var world := _prepared_world()
	kill_the_player(world)
	wait_for_the_death(world, true)
	assert_eq(repository.saved_documents.size(), 0, "in der Wartezeit")

	world.run_frame(0.1)

	_assert_booked_once()


func test_escape_during_the_death_neither_books_nor_closes() -> void:
	var world := _prepared_world()
	kill_the_player(world)
	watch_signals(world)

	world._unhandled_input(escape())

	assert_eq(repository.saved_documents.size(), 0)
	assert_signal_not_emitted(world, "exit_requested")
	assert_false(get_tree().paused)
	wait_for_the_death(world)
	_assert_booked_once()


func test_giving_up_after_the_death_is_not_possible() -> void:
	var world := _prepared_world()
	kill_the_player(world)

	give_up(world)

	assert_false(world.is_paused())
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.DYING)
	assert_eq(repository.saved_documents.size(), 0)
	wait_for_the_death(world)
	_assert_booked_once()


func test_nothing_after_the_end_books_a_second_time() -> void:
	var world := _prepared_world()
	give_up(world)
	var saves_after_the_end := repository.saved_documents.size()

	give_up(world)
	world.forfeit()
	play_frames(world, 30)
	world._unhandled_input(escape())

	assert_eq(repository.saved_documents.size(), saves_after_the_end)
	_assert_booked_once()


func test_a_victory_books_once() -> void:
	no_enemies_in_the_waves()
	var world := build_world()
	world.get_run().collect_loot("raw_ore_copper", 3)
	world.get_run().record_kills(2)
	world.get_run().add_damage_dealt(17.0)
	win_the_run(world)
	var saves_after_the_end := repository.saved_documents.size()

	play_frames(world, 30)
	give_up(world)

	assert_eq(repository.saved_documents.size(), saves_after_the_end)
	_assert_booked_once()


func test_run_finished_comes_once() -> void:
	var world := _prepared_world()
	watch_signals(world)
	kill_the_player(world)
	wait_for_the_death(world)

	play_frames(world, 10)
	world._unhandled_input(escape())

	assert_signal_emit_count(world, "run_finished", 1)


func test_a_world_closed_on_the_start_screen_books_nothing() -> void:
	var world := build_world(true, false)
	world._unhandled_input(escape())

	world.get_parent().remove_child(world)

	assert_eq(repository.saved_documents.size(), 0)


func test_a_won_run_books_the_tier_as_cleared() -> void:
	no_enemies_in_the_waves()
	var world := build_world()

	win_the_run(world)

	var entry: DungeonProgressEntry = GameState.save_data.dungeon_progress[dungeon.id]
	assert_eq(entry.highest_cleared_tier, dungeon.min_tier)
	assert_eq(entry.last_selected_tier, dungeon.min_tier)


func test_a_lost_run_books_no_cleared_tier_but_remembers_the_tier() -> void:
	var world := _prepared_world()

	give_up(world)

	var entry: DungeonProgressEntry = GameState.save_data.dungeon_progress[dungeon.id]
	assert_eq(entry.highest_cleared_tier, 0)
	assert_eq(entry.last_selected_tier, dungeon.min_tier)


func test_the_result_shows_the_fireball_kills_and_a_wish_for_the_talents_goes_up() -> void:
	var world := _prepared_world()
	var deaths: Array[EnemyDeath] = []
	for _kill in 3:
		var death := EnemyDeath.create(Vector2.ZERO, EnemyFixture.build_melee())
		death.source_ability_id = AbilityHit.SOURCE_FIREBALL
		deaths.append(death)
	world.get_run().record_deaths(deaths)
	watch_signals(world)

	give_up(world)

	var row := world.get_node("%ResultScreen").get_node("%MasteryRow") as MasteryResultRow
	assert_true(row.visible)
	assert_eq((row.get_node("%KillsLabel") as Label).text, "Feuerball-Kills: +3 (gesamt 3)")
	row.talents_requested.emit()
	assert_signal_emitted_with_parameters(
		world, "feature_requested", [FeatureFlags.Feature.TALENTS]
	)
