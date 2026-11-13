extends DungeonWorldTestCase

# Neu (die Referenz hat keine Tests zu DungeonWorld.ts): Aufbau der Welt, Bewegung der Figur,
# Spawnen nach dem Wellenplan, Deckel des Deltas, Schaden an der Figur, Feuerball und Debug.


func test_the_world_shows_its_floor_and_the_camera_fits_it() -> void:
	var world := build_world()
	var floor_rect := world.get_node("%Floor") as ColorRect

	assert_eq(floor_rect.size, Vector2(3000.0, 1688.0))
	assert_eq(floor_rect.color, Color8(0x3a, 0x3a, 0x3a))
	assert_eq((world.get_node("%LetterboxFill") as ColorRect).color, Color8(0x05, 0x05, 0x06))
	assert_eq((world.get_node("%Camera") as Camera2D).position, Vector2(1500.0, 844.0))
	world.fit_camera_to(Vector2(1920.0, 1080.0))
	# Der kleinere Faktor: 1920 / 3000 = 0,64, 1080 / 1688 = 0,6398.
	assert_almost_eq((world.get_node("%Camera") as Camera2D).zoom.x, 1080.0 / 1688.0, 0.0001)


func test_the_player_starts_at_the_start_with_full_life_of_the_final_stats() -> void:
	var world := build_world()

	assert_eq(world.get_player().position, Vector2(1500.0, 844.0))
	assert_eq(world.get_player_vitals().hp, final_stats().max_hp.total)
	assert_eq(world.get_player_vitals().max_hp, final_stats().max_hp.total)


func test_the_player_walks_with_the_move_speed_of_the_final_stats() -> void:
	without_waves()
	var world := build_world()
	Input.action_press(&"move_right")

	world.run_frame(0.5)

	var expected_x := 1500.0 + final_stats().move_speed.total * 0.5
	assert_almost_eq(world.get_player().position.x, expected_x, 0.01)


func test_the_delta_is_capped_at_the_max_frame_delta() -> void:
	without_waves()
	var world := build_world()

	world.run_frame(5.0)

	var max_s := game_content.game_config.max_frame_delta_ms / 1000.0
	assert_almost_eq(world.get_run().get_elapsed_seconds(), max_s, 0.0001)


func test_enemies_spawn_by_the_wave_plan_outside_the_edge() -> void:
	var world := build_world()

	world.run_frame(FRAME_S)

	assert_eq(world.get_horde().get_alive_count(), 1, "sofort bereit")
	# Gespawnt 80 außerhalb; im selben Frame läuft er schon ein Stück hinein (240 mal 0,016 s).
	var position := world.get_horde().get_enemies()[0].position
	var is_outside := (
		position.x < -70.0 or position.x > 3070.0 or position.y < -70.0 or position.y > 1758.0
	)
	assert_true(is_outside, "%s" % position)
	assert_eq(world.get_enemy_views().get_enemy_view_count(), 1)


func test_the_total_number_of_living_enemies_is_capped() -> void:
	config.max_total_alive_enemies = 2
	# Ohne Feuerball: Ein Getöteter zählt bis zum nächsten Schritt noch mit (wie in der Referenz).
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var world := build_world()

	world.run_frame(1.0)
	world.run_frame(1.0)

	assert_eq(world.get_horde().get_alive_count(), 2)


func test_a_touching_skeleton_hurts_the_player_with_its_contact_damage() -> void:
	without_waves()
	var world := build_world()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var skeleton := spawn_enemy(world, "skeleton_melee", Vector2(1530.0, 844.0))
	var damage := (skeleton.get_def() as MeleeEnemyDef).contact_damage
	watch_signals(world)

	play_frames(world, 30)

	assert_almost_eq(
		world.get_player_vitals().hp, final_stats().max_hp.total - damage, 0.5, "ein Schlag"
	)
	assert_signal_emitted(world, "player_hp_changed")


func test_the_fireball_fires_at_the_nearest_enemy_and_hits_it() -> void:
	without_waves()
	var world := build_world()
	var skeleton := spawn_enemy(world, "skeleton_melee", Vector2(1800.0, 844.0))
	var hp_before := skeleton.hp

	play_frames(world, 40)

	assert_lt(skeleton.hp, hp_before, "getroffen")
	assert_gt(world.get_run().get_damage_dealt(), 0.0)
	assert_eq(world.get_run().get_damage_dealt(), hp_before - skeleton.hp)


func test_a_chosen_talent_makes_the_fireball_of_the_run_faster() -> void:
	without_waves()
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"fireball": AbilityMasteryProgress.create(&"fireball", 200, [1] as Array[int])
	}
	start_game_with(SaveData.create_new(game_content).with_ability_mastery(mastery))
	var world := build_world()
	spawn_enemy(world, "skeleton_melee", Vector2(2400.0, 844.0))
	var base_speed := game_content.dungeon.abilities.fireball.projectile_speed_px

	for _frame in 40:
		play_frames(world, 1)
		if not world.get_fireball().get_projectiles().is_empty():
			break

	var flight := world.get_fireball().get_projectiles()[0].flight
	assert_almost_eq(flight.velocity.length(), base_speed * 1.15, 0.01, "Windfeuer: +15 %")


func test_a_kill_by_the_fireball_counts_for_the_fireball() -> void:
	without_waves()
	var world := build_world()
	var skeleton := spawn_enemy(world, "skeleton_melee", Vector2(1800.0, 844.0))

	for _frame in 20:
		play_frames(world, 20)
		if world.get_horde().get_alive_count() == 0:
			break

	assert_lt(skeleton.hp, 0.0001, "tot")
	assert_eq(world.get_run().get_kills(), 1)
	assert_eq(
		world.get_run().get_kills_by_ability(), {&"fireball": 1} as Dictionary[StringName, int]
	)


func test_a_kill_without_a_source_counts_only_in_the_total() -> void:
	without_waves()
	var world := build_world()
	var skeleton := spawn_enemy(world, "skeleton_melee", Vector2(400.0, 300.0))
	world.get_horde().apply_damage(skeleton.id, 100000.0)

	play_frames(world, 1)

	assert_eq(world.get_run().get_kills(), 1)
	assert_eq(world.get_run().get_kills_by_ability(), {} as Dictionary[StringName, int])


func test_a_dev_switch_turns_the_fireball_off_only_in_a_debug_build() -> void:
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var debug_world := build_world(true)
	var debug_target := spawn_enemy(debug_world, "skeleton_melee", Vector2(2000.0, 844.0))
	play_frames(debug_world, 40)
	assert_eq(debug_target.hp, debug_target.get_def().hp, "im Debug-Build aus")

	var release_world := build_world(false)
	var release_target := spawn_enemy(release_world, "skeleton_melee", Vector2(2000.0, 844.0))
	play_frames(release_world, 40)
	assert_lt(release_target.hp, release_target.get_def().hp, "im Release-Build an")


func test_the_hitbox_debug_toggles_only_in_a_debug_build() -> void:
	var debug_world := build_world(true)
	debug_world.toggle_debug()
	assert_true(debug_world.get_player().is_debug_visible())
	assert_true(debug_world.get_enemy_views().is_debug_visible())
	assert_true(debug_world.get_fireball().is_debug_visible())

	var release_world := build_world(false)
	release_world.toggle_debug()
	assert_false(release_world.get_player().is_debug_visible())


func test_the_player_is_sorted_by_its_feet_like_the_enemies() -> void:
	without_waves()
	var world := build_world()
	world.run_frame(FRAME_S)

	assert_eq(world.get_player().z_index, roundi(world.get_player().get_foot_y()))


func test_a_new_wave_is_reported_once() -> void:
	# Wellen ohne Gegner (Anzahl 0): Die Figur überlebt die 31 Sekunden sicher.
	for wave in dungeon.scripted_waves:
		wave.spawns[0].count = 0
	var world := build_world()
	watch_signals(world)

	for second in 31:
		world.run_frame(1.0)

	assert_signal_emit_count(world, "wave_changed", 1)
	assert_signal_emitted_with_parameters(world, "wave_changed", [2])
