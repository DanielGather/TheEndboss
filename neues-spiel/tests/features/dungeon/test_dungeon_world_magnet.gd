extends DungeonWorldTestCase

# Neu (PRD_Magnet_Pickup 2.3 und 7, ohne Vorbild in TheIdle): der Magnet in der Welt. Ohne Wellen
# und ohne Feuerball; die Config aus `DungeonConfigFixture` (Magnet mit den Standardwerten: erster
# nach 60 s, Aufnahme 40, Zug × 2,5; EXP-Schwellen 10, 15, 22). Frames zu 1 s bringen den Lauf
# schnell auf 60 s (ein Frame ist auf `max_frame_delta_ms` 1000 gedeckelt).


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


func _magnets(world: DungeonWorld) -> DungeonMagnets:
	return world.get_node("%Magnets") as DungeonMagnets


func _play_seconds(world: DungeonWorld, seconds: int) -> void:
	for second in seconds:
		world.run_frame(1.0)


func test_after_sixty_seconds_one_magnet_lies_in_the_world() -> void:
	var world := build_world()

	_play_seconds(world, 59)
	assert_eq(_magnets(world).get_field().get_magnets().size(), 0, "59 s")
	_play_seconds(world, 1)

	assert_eq(_magnets(world).get_field().get_magnets().size(), 1, "60 s")
	var magnet := _magnets(world).get_field().get_magnets()[0]
	assert_not_null(_magnets(world).get_display(magnet.id))
	var distance := magnet.pickup.origin.distance_to(world.get_player().position)
	assert_between(distance, 400.0, 1100.0)


func test_no_second_magnet_while_the_first_one_lies() -> void:
	var world := build_world()

	_play_seconds(world, 125)

	assert_eq(_magnets(world).get_field().get_magnets().size(), 1)


func test_walking_to_the_magnet_pulls_every_orb_and_their_xp_arrives() -> void:
	# Drei Orbs in den Ecken (5 + 5 + 5 EXP), weit weg von der Figur: 15 EXP heben auf Level 2.
	var world := build_world()
	_play_seconds(world, 60)
	for corner: Vector2 in [Vector2(100, 100), Vector2(2900, 100), Vector2(2900, 1600)]:
		world.get_loot().get_exp_orbs().spawn(corner, 5, config.exp_orb, seeded(1))
	play_frames(world, 20)
	var magnet := _magnets(world).get_field().get_magnets()[0]

	world.get_player().place_at(magnet.pickup.rest_position)
	play_frames(world, 1)

	assert_eq(_magnets(world).get_field().get_magnets().size(), 0, "aufgehoben")
	for orb in world.get_loot().get_exp_orbs().get_orbs():
		assert_eq(orb.pickup.state, LootPickup.State.MAGNET)
	play_frames(world, 200)
	assert_eq(world.get_loot().get_exp_orbs().get_orbs().size(), 0)
	assert_eq(world.get_run().get_leveling().get_level(), 2)


func test_a_disabled_magnet_never_appears_in_the_world() -> void:
	config.magnet.enabled = false
	var world := build_world()

	_play_seconds(world, 200)

	assert_eq(_magnets(world).get_field().get_magnets().size(), 0)


func test_the_magnet_takes_no_rolls_from_the_random_numbers_of_the_run() -> void:
	# Eigener Zufall (wie die Elites): Ein Magnet mehr oder weniger ändert die Würfe des Laufs nicht.
	var with_magnet := build_world()
	config = DungeonConfigFixture.build_config()
	config.magnet.enabled = false
	var without_magnet := build_world()

	_play_seconds(with_magnet, 61)
	_play_seconds(without_magnet, 61)

	assert_eq(with_magnet.rng_override.state, without_magnet.rng_override.state)
