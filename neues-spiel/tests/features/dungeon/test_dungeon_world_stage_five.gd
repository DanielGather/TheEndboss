extends DungeonWorldTestCase

# Neu (PRD Fähigkeiten-Upgrades 6): Die Stufe 5 der Fähigkeiten in der Welt. Die Feuerwelle schickt
# kurz nach dem Puls einen zweiten, und Gegner im Flammenmantel nehmen von allem mehr Schaden.
# Gewählt wird über die echten Optionen; der Feuerball ist abgeschaltet, damit nur die Fähigkeit
# trifft.


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


func _choose(world: DungeonWorld, option_id: String, times: int) -> void:
	for pick in times:
		world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
		world.choose_upgrade(option_id)


func test_the_firewave_pulses_a_second_time_after_the_delay_at_stage_five() -> void:
	var world := build_world()
	_choose(world, "fire_wave", 5)
	var delay_ms := _delay_of_the_second_wave()
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2(1650.0, 844.0))
	enemy.hp = 1000000.0

	world.run_frame(FRAME_S)
	var after_first := enemy.hp
	assert_lt(after_first, 1000000.0, "der erste Puls trifft")
	world.run_frame((delay_ms - 50.0) / 1000.0)
	assert_eq(enemy.hp, after_first, "noch nicht")
	world.run_frame(0.1)

	assert_lt(enemy.hp, after_first, "der zweite Puls trifft")
	assert_eq((world.get_node("%Firewave") as FirewaveView).get_ring_count(), 2)


func test_the_firewave_has_no_second_pulse_below_stage_five() -> void:
	var world := build_world()
	_choose(world, "fire_wave", 4)
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2(1650.0, 844.0))
	enemy.hp = 1000000.0

	world.run_frame(FRAME_S)
	var after_first := enemy.hp
	# Der erste Puls legt den Brand auf (Feuer, PRD Elemente und Zustände 6.2): ein Takt fällt in
	# die halbe Sekunde, ein zweiter Puls nicht.
	var status := game_content.dungeon.status_effects
	var one_burn_tick := (
		(1000000.0 - after_first)
		* status.burn_base_damage_per_s_percent
		/ 100.0
		* status.burn_tick_ms
		/ 1000.0
	)
	world.run_frame(0.5)

	assert_almost_eq(after_first - enemy.hp, one_burn_tick, 0.0001)


func test_enemies_in_the_cloak_take_more_damage_from_everything_at_stage_five() -> void:
	var world := build_world()
	_choose(world, "flame_cloak", 5)
	var inside := spawn_enemy(world, "skeleton_melee", Vector2(1650.0, 844.0))
	var outside := spawn_enemy(world, "skeleton_melee", Vector2(1100.0, 844.0))
	inside.hp = 1000000.0
	outside.hp = 1000000.0
	world.run_frame(FRAME_S)
	var cloak_radius := world._unlocked.vulnerability_radius_px
	assert_gt(cloak_radius, 0.0)
	var hit := AbilityHit.create(str(outside.id), 100.0)
	var hit_inside := AbilityHit.create(str(inside.id), 100.0)
	inside.hp = 1000000.0
	outside.hp = 1000000.0

	world._apply_hits([hit, hit_inside] as Array[AbilityHit])

	assert_almost_eq(1000000.0 - outside.hp, 100.0, 0.001)
	assert_almost_eq(1000000.0 - inside.hp, 110.0, 0.001, "plus 10 % im Mantel")


func test_without_stage_five_the_cloak_does_not_change_the_damage() -> void:
	var world := build_world()
	_choose(world, "flame_cloak", 4)
	var inside := spawn_enemy(world, "skeleton_melee", Vector2(1650.0, 844.0))
	world.run_frame(FRAME_S)
	inside.hp = 1000000.0

	world._apply_hits([AbilityHit.create(str(inside.id), 100.0)] as Array[AbilityHit])

	assert_almost_eq(1000000.0 - inside.hp, 100.0, 0.001)


func _delay_of_the_second_wave() -> float:
	var wave := game_content.dungeon.abilities.get_upgrade("fire_wave")
	return (wave.get_effect_for_stack(5) as FirewaveSecondWaveEffect).delay_ms
