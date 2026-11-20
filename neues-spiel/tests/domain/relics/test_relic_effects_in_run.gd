extends GutTest

# PRD_Sockel_Praegen 4.3, 7 und 12, Etappe 5: Seherauge erhöht die Karten je Level-up (höchstens
# `max_choices_per_level_up`), Glutsplitter landet in derselben Prozent-Summe wie die Upgrades
# (+15 % Glühende Macht + 17 % Relikt = × 1,32), Magnetstein vergrößert den Radius der Item-Drops.


func _commons(count: int) -> Array[AbilityUpgradeOption]:
	var options: Array[AbilityUpgradeOption] = []
	for index in count:
		options.append(UpgradeRollFixture.option("common_%d" % index))
	return options


func test_the_seer_eye_adds_a_card_up_to_the_maximum() -> void:
	var pool := UpgradePoolConfig.new()
	var options := _commons(8)
	var state := UpgradeRollFixture.state_for(options)
	var modifiers := RunModifiers.create_neutral()
	modifiers.extra_choices = 1
	state.apply_run_modifiers(modifiers)

	var cards := UpgradeRoller.roll(state, options, pool, UpgradeRollFixture.seeded(1))

	assert_eq(cards.size(), pool.choices_per_level_up + 1)
	modifiers.extra_choices = 9
	state.apply_run_modifiers(modifiers)
	pool.max_choices_per_level_up = 5
	assert_eq(UpgradeRoller.roll(state, options, pool, UpgradeRollFixture.seeded(1)).size(), 5)


func test_the_ember_shard_adds_to_the_same_percent_sum_as_the_upgrades() -> void:
	var upgrade := DamageBonusEffect.new()
	upgrade.percent = 15.0
	var modifiers := RunModifiers.create_neutral()
	modifiers.ability_damage_percent[DungeonAbility.Id.FIREBALL] = 0.17
	var relic_effect := modifiers.get_damage_effects()[DungeonAbility.Id.FIREBALL]

	var stats := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[upgrade, relic_effect] as Array[AbilityUpgradeEffect]
	)

	assert_almost_eq(stats.damage_per_hit, 10.0 * 1.32, 0.0001)


func _drop_state_after_landing(radius_factor: float) -> LootPickup.State:
	var config := ItemDropLootConfig.new()
	config.motion = LootMotionConfig.new()
	var field := ItemDropField.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	field.spawn(Vector2(100.0, 0.0), RolledItemDrop.create("ingot_copper", 1), config, rng)
	field.advance(config.motion.pop_duration_ms + 1.0, Vector2.ZERO, config, radius_factor)
	field.advance(1.0, Vector2.ZERO, config, radius_factor)
	return field.get_drops()[0].pickup.state


func test_the_magnet_stone_widens_the_pickup_of_item_drops() -> void:
	# Radius 40 px, das Item landet 66 bis 134 px entfernt: ohne Bonus liegt es, mit × 4 fliegt es.
	assert_eq(_drop_state_after_landing(1.0), LootPickup.State.IDLE)
	assert_eq(_drop_state_after_landing(4.0), LootPickup.State.MAGNET)
