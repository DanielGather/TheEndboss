extends GutTest

# `with_values` entspricht createItemStats in computeStats.ts (TheIdle).


func test_with_values_defaults_every_stat_to_0_and_only_overrides_what_is_passed_in() -> void:
	var stats := StatBlock.with_values({Stats.StatKey.MAX_HP: 10.0})

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		var expected_value := 10.0 if stat_key == Stats.StatKey.MAX_HP else 0.0
		assert_eq(stats.get_value(stat_key), expected_value, Stats.get_key_name(stat_key))


func test_new_block_has_all_stats_at_0() -> void:
	var stats := StatBlock.new()

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))


func test_set_value_writes_the_field_of_exactly_that_stat() -> void:
	for changed_key: Stats.StatKey in Stats.StatKey.values():
		var stats := StatBlock.new()

		stats.set_value(changed_key, 7.0)

		for stat_key: Stats.StatKey in Stats.StatKey.values():
			var expected_value := 7.0 if stat_key == changed_key else 0.0
			assert_eq(stats.get_value(stat_key), expected_value, Stats.get_key_name(changed_key))


func test_named_fields_match_the_stat_keys() -> void:
	var value_per_stat: Dictionary[Stats.StatKey, float] = {
		Stats.StatKey.MAX_HP: 1.0,
		Stats.StatKey.HP_REGEN: 2.0,
		Stats.StatKey.ATTACK_DAMAGE: 3.0,
		Stats.StatKey.MOVE_SPEED: 4.0,
		Stats.StatKey.CRIT_CHANCE: 5.0,
		Stats.StatKey.CRIT_DAMAGE: 6.0,
		Stats.StatKey.LIFESTEAL: 7.0,
		Stats.StatKey.COOLDOWN_REDUCTION: 8.0,
	}

	var stats := StatBlock.with_values(value_per_stat)

	assert_eq(stats.max_hp, 1.0)
	assert_eq(stats.hp_regen, 2.0)
	assert_eq(stats.attack_damage, 3.0)
	assert_eq(stats.move_speed, 4.0)
	assert_eq(stats.crit_chance, 5.0)
	assert_eq(stats.crit_damage, 6.0)
	assert_eq(stats.lifesteal, 7.0)
	assert_eq(stats.cooldown_reduction, 8.0)


func test_block_with_finite_values_is_valid_including_negative_ones() -> void:
	var stats := StatBlock.with_values({Stats.StatKey.ATTACK_DAMAGE: -1000.0})

	assert_eq(stats.validate(), [] as Array[String])


func test_values_that_are_not_finite_are_reported_with_the_stat_name() -> void:
	var stats := StatBlock.with_values(
		{Stats.StatKey.LIFESTEAL: NAN, Stats.StatKey.MOVE_SPEED: INF}
	)

	var problems := stats.validate()

	assert_eq(problems.size(), 2)
	assert_string_contains(problems[0], "MOVE_SPEED")
	assert_string_contains(problems[1], "LIFESTEAL")
