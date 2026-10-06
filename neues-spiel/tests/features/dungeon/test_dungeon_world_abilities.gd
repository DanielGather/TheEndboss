extends DungeonWorldTestCase

# Neu (die Referenz hat keine Tests zu DungeonWorld.ts und den Controllern der Fähigkeiten): die
# freischaltbaren Fähigkeiten in der Welt. Freigeschaltet wird über die Wahl der echten Option
# ("unlock_firewave" ...); der Feuerball ist in diesen Tests abgeschaltet (Dev-Schalter), damit nur
# die Fähigkeit trifft. Der Schaden hängt an `attack_damage` (Regel 9), deshalb vergleichen die
# Tests mit den effektiven Werten der Domain, nicht mit festen Zahlen.


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


## Schaltet die Fähigkeit über die Wahl ihrer Option frei (ein Level-up, dann die Wahl).
func unlock(world: DungeonWorld, option_id: String) -> void:
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	world.choose_upgrade(option_id)


func _firewave_stats() -> FirewaveStats:
	return FirewaveStats.compute(
		game_content.dungeon.abilities.firewave,
		AbilityCharacterStats.from_final_stats(final_stats(), game_content.character_config)
	)


func test_without_unlocking_there_is_no_firewave() -> void:
	var world := build_world()
	var skeleton := spawn_enemy(world, "skeleton_melee", Vector2(1650.0, 844.0))

	play_frames(world, 5)

	assert_false(world.is_ability_unlocked(DungeonAbility.Id.FIREWAVE))
	assert_eq(skeleton.hp, skeleton.get_def().hp)


func test_the_firewave_pulses_at_once_after_unlocking_and_hits_every_enemy_in_its_radius() -> void:
	# Radius 220 plus Gegnerradius 24: 150 und 240 entfernt getroffen, 400 nicht.
	var world := build_world()
	unlock(world, "unlock_firewave")
	var near := spawn_enemy(world, "skeleton_melee", Vector2(1650.0, 844.0))
	var edge := spawn_enemy(world, "skeleton_melee", Vector2(1500.0, 1084.0))
	var far := spawn_enemy(world, "skeleton_melee", Vector2(1900.0, 844.0))

	world.run_frame(FRAME_S)

	assert_true(world.is_ability_unlocked(DungeonAbility.Id.FIREWAVE))
	assert_lt(near.hp, near.get_def().hp)
	assert_lt(edge.hp, edge.get_def().hp)
	assert_eq(far.hp, far.get_def().hp)
	assert_eq((world.get_node("%Firewave") as FirewaveView).get_ring_count(), 1)


func test_the_firewave_damage_is_the_one_of_its_effective_stats() -> void:
	var world := build_world()
	unlock(world, "unlock_firewave")
	var skeleton := spawn_enemy(world, "skeleton_melee", Vector2(1650.0, 844.0))
	skeleton.hp = 1000000.0

	world.run_frame(FRAME_S)

	var damage := 1000000.0 - skeleton.hp
	var expected := _firewave_stats().damage_per_pulse
	var crit := expected * final_stats().crit_damage.total
	assert_true(is_equal_approx(damage, expected) or is_equal_approx(damage, crit), "%s" % damage)
	assert_eq(world.get_run().get_damage_dealt(), damage)


func test_the_next_pulse_comes_after_its_cooldown() -> void:
	var world := build_world()
	unlock(world, "unlock_firewave")
	world.run_frame(FRAME_S)
	var cooldown_frames := ceili(_firewave_stats().cooldown_ms / 100.0)

	for frame in cooldown_frames - 1:
		world.run_frame(0.1)
	var view := world.get_node("%Firewave") as FirewaveView
	assert_eq(view.get_ring_count(), 0, "der erste Ring ist ausgeblendet")
	world.run_frame(0.1)
	assert_eq(view.get_ring_count(), 1, "der nächste Puls")
