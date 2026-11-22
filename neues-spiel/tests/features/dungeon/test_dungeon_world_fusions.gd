extends DungeonWorldTestCase

# Neu (PRD Fähigkeiten-Wandlung 3.3 und 5): Wandlung oder Verschmelzung im echten Lauf.


func _overlay_of(world: DungeonWorld) -> LevelUpOverlay:
	return world.get_node("%LevelUpOverlay") as LevelUpOverlay


func _level_up_and_choose(world: DungeonWorld, option_id: String) -> void:
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	world.choose_upgrade(option_id)


func _offered_ids(world: DungeonWorld) -> Array[String]:
	var ids: Array[String] = []
	for option in world.get_offered_choices():
		ids.append(option.id)
	return ids


func test_declined_meteor_and_wave_bring_the_ember_quake_left_of_the_wave_transformations() -> void:
	without_waves()
	var world := build_world()
	for stage in 5:
		_level_up_and_choose(world, "unlock_meteor_shower")
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	_overlay_of(world).decline_requested.emit()
	world.choose_upgrade(world.get_offered_choices()[0].id)
	for stage in 5:
		_level_up_and_choose(world, "fire_wave")

	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())

	var offered := _offered_ids(world)
	assert_eq(offered[0], "ember_quake", str(offered))
	assert_true(offered.has("firewave_shockwave"), str(offered))

	world.choose_upgrade("ember_quake")

	var upgrades := world.get_run().get_leveling().get_upgrades()
	assert_true(upgrades.is_ability_active(DungeonAbility.Id.EMBER_QUAKE))
	assert_false(upgrades.is_ability_active(DungeonAbility.Id.METEOR_SHOWER))
	assert_false(upgrades.is_ability_active(DungeonAbility.Id.FIREWAVE))
