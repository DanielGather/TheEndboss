extends DungeonWorldTestCase

# Neu (die Referenz hat keine Tests zu DungeonWorld.ts): Ablauf des Laufs in der Welt: Tod mit
# Verzögerung, Endbedingung, Buchung erst am Ende, Dev-Start-EXP nur im Debug-Build, Lebensraub.
# Start-Bildschirm und Ergebnis prüft `test_dungeon_world_flow.gd`, Pause und Aufgeben
# `test_dungeon_world_pause.gd`, das einmalige Buchen `test_dungeon_world_booking.gd`, das Level-up
# `test_dungeon_world_level_up.gd`.


func test_when_the_player_dies_the_run_waits_for_the_death_then_ends_as_died() -> void:
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var world := build_world()
	watch_signals(world)
	kill_the_player(world)

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.DYING)
	assert_eq(world.get_player().get_animation_name(), &"death")
	wait_for_the_death(world, true)
	assert_signal_not_emitted(world, "run_finished")
	world.run_frame(0.1)

	assert_eq(world.get_run().get_ending(), DungeonRun.Ending.DIED)
	assert_signal_emit_count(world, "run_finished", 1)


func test_nothing_is_saved_during_the_run_only_at_its_end() -> void:
	without_waves()
	var world := build_world()
	world.get_run().collect_loot("raw_ore_copper", 3)
	world.get_run().record_kills(2)
	world.get_run().add_damage_dealt(17.0)
	play_frames(world, 20)
	assert_eq(repository.saved_documents.size(), 0, "während des Laufs")

	give_up(world)

	assert_gt(repository.saved_documents.size(), 0)
	assert_eq(GameState.save_data.holdings.count_of("raw_ore_copper"), 3)
	assert_eq(GameState.save_data.account_stats.dungeon_kill_count, 2)
	assert_eq(GameState.save_data.account_stats.total_damage_dealt, 17.0)


func test_all_enemies_defeated_after_the_last_wave_completes_the_run() -> void:
	no_enemies_in_the_waves()
	var world := build_world()
	watch_signals(world)
	for second in 59:
		world.run_frame(1.0)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)

	world.run_frame(1.0)

	assert_eq(world.get_run().get_ending(), DungeonRun.Ending.COMPLETED)
	var result := get_signal_parameters(world, "run_finished")[0] as DungeonRunResult
	assert_almost_eq(result.elapsed_seconds, 60.0, 0.001)


func test_the_dev_starting_xp_counts_only_in_a_debug_build() -> void:
	without_waves()
	dev_config.starting_xp = 10
	var debug_world := build_world(true)
	assert_eq(debug_world.get_run().get_leveling().get_level(), 2)
	debug_world.choose_upgrade(debug_world.get_offered_choices()[0].id)

	var release_world := build_world(false)
	assert_eq(release_world.get_run().get_leveling().get_level(), 1)


func test_the_dev_starting_xp_counts_with_the_start_not_on_the_start_screen() -> void:
	without_waves()
	dev_config.starting_xp = 10
	var world := build_world(true, false)
	assert_eq(world.get_run().get_leveling().get_level(), 1, "bereit")
	assert_false(get_tree().paused)

	world.start_run()

	assert_eq(world.get_run().get_leveling().get_level(), 2)


func test_lifesteal_heals_from_the_damage_dealt() -> void:
	without_waves()
	var world := build_world()
	world.get_player_vitals().take_damage(50.0)
	var hp_before := world.get_player_vitals().hp
	var skeleton := spawn_enemy(world, "skeleton_melee", Vector2(1800.0, 844.0))
	var lifesteal := final_stats().lifesteal.total

	play_frames(world, 40)

	var dealt := world.get_run().get_damage_dealt()
	assert_gt(dealt, 0.0, "getroffen")
	assert_lt(skeleton.hp, skeleton.get_def().hp)
	assert_gte(world.get_player_vitals().hp, hp_before + dealt * lifesteal - 0.001)
