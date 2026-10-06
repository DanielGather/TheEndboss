extends DungeonWorldTestCase

# Neu (die Referenz hat keine Tests zu DungeonWorld.ts): Ablauf des Laufs in der Welt: Tod mit
# Verzögerung, Endbedingung, Buchung erst am Ende, Aufgeben mit Esc, Level-up mit Pause und Wahl,
# Dev-Start-EXP nur im Debug-Build, Lebensraub.


func _kill_the_player(world: DungeonWorld) -> void:
	world.get_player_vitals().take_damage(world.get_player_vitals().max_hp - 1.0)
	var skeleton := spawn_enemy(world, "skeleton_melee", world.get_player().position)
	skeleton.hp = 1000000.0
	for frame in 60:
		world.run_frame(FRAME_S)
		if world.get_run().get_phase() != DungeonRun.Phase.RUNNING:
			return


func test_when_the_player_dies_the_run_waits_for_the_death_then_ends_as_died() -> void:
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var world := build_world()
	watch_signals(world)
	_kill_the_player(world)

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.DYING)
	assert_eq(world.get_player().get_animation_name(), &"death")
	# In Frames zu 100 ms (ein Frame ist auf `max_frame_delta_ms` gedeckelt).
	var frames := roundi(world.get_player().config.death_result_delay_ms / 100.0)
	for frame in frames - 1:
		world.run_frame(0.1)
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

	world.forfeit()

	assert_gt(repository.saved_documents.size(), 0)
	assert_eq(GameState.save_data.inventory.get("raw_ore_copper", 0), 3)
	assert_eq(GameState.save_data.account_stats.dungeon_kill_count, 2)
	assert_eq(GameState.save_data.account_stats.total_damage_dealt, 17.0)


func test_the_result_is_booked_only_once() -> void:
	without_waves()
	var world := build_world()
	world.get_run().collect_loot("raw_ore_copper", 3)
	world.forfeit()
	world.forfeit()
	world.run_frame(FRAME_S)

	assert_eq(GameState.save_data.inventory.get("raw_ore_copper", 0), 3)


func test_all_enemies_defeated_after_the_last_wave_completes_the_run() -> void:
	for wave in config.waves:
		wave.spawns[0].count = 0
	var world := build_world()
	watch_signals(world)
	for second in 59:
		world.run_frame(1.0)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)

	world.run_frame(1.0)

	assert_eq(world.get_run().get_ending(), DungeonRun.Ending.COMPLETED)
	var result := get_signal_parameters(world, "run_finished")[0] as DungeonRunResult
	assert_almost_eq(result.elapsed_seconds, 60.0, 0.001)


func test_escape_gives_up_books_and_closes() -> void:
	without_waves()
	var world := build_world()
	world.get_run().collect_loot("raw_ore_copper", 2)
	watch_signals(world)
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true

	world._unhandled_input(escape)

	assert_eq(world.get_run().get_ending(), DungeonRun.Ending.DIED)
	assert_signal_emitted(world, "exit_requested")
	assert_eq(GameState.save_data.inventory.get("raw_ore_copper", 0), 2)


func test_a_level_up_pauses_and_offers_the_choices_of_the_config() -> void:
	without_waves()
	var world := build_world()
	watch_signals(world)

	world.gain_xp(10)

	assert_true(get_tree().paused)
	assert_eq(world.get_offered_choices().size(), config.upgrade_choices_per_level_up)
	assert_signal_emitted(world, "level_up_offered")
	var buttons := (world.get_node("%LevelUpPlaceholder") as LevelUpPlaceholder).get_buttons()
	assert_eq(buttons.size(), config.upgrade_choices_per_level_up)


func test_choosing_an_upgrade_applies_it_and_resumes() -> void:
	without_waves()
	var world := build_world()
	watch_signals(world)
	world.gain_xp(10)
	var chosen := world.get_offered_choices()[0]

	world.choose_upgrade(chosen.id)

	assert_false(get_tree().paused)
	assert_eq(world.get_run().get_leveling().get_chosen_upgrade_ids(), [chosen.id] as Array[String])
	assert_signal_emitted(world, "run_resumed")
	assert_eq(world.get_offered_choices().size(), 0)


func test_a_button_of_the_placeholder_chooses_its_upgrade() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)
	var buttons := (world.get_node("%LevelUpPlaceholder") as LevelUpPlaceholder).get_buttons()
	var expected_id := world.get_offered_choices()[1].id

	buttons[1].pressed.emit()

	assert_eq(
		world.get_run().get_leveling().get_chosen_upgrade_ids(), [expected_id] as Array[String]
	)


func test_every_level_of_a_big_xp_gain_gets_its_own_choice() -> void:
	without_waves()
	var world := build_world()
	watch_signals(world)
	world.gain_xp(25)

	world.choose_upgrade(world.get_offered_choices()[0].id)

	assert_true(get_tree().paused, "das zweite Level-up")
	assert_signal_emit_count(world, "level_up_offered", 2)
	assert_signal_not_emitted(world, "run_resumed")


func test_without_pause_on_level_up_the_tree_keeps_running() -> void:
	without_waves()
	config.pause_on_level_up = false
	var world := build_world()

	world.gain_xp(10)

	assert_false(get_tree().paused)
	assert_eq(world.get_offered_choices().size(), config.upgrade_choices_per_level_up)


func test_the_dev_starting_xp_counts_only_in_a_debug_build() -> void:
	without_waves()
	dev_config.starting_xp = 10
	var debug_world := build_world(true)
	assert_eq(debug_world.get_run().get_leveling().get_level(), 2)
	debug_world.choose_upgrade(debug_world.get_offered_choices()[0].id)

	var release_world := build_world(false)
	assert_eq(release_world.get_run().get_leveling().get_level(), 1)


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
