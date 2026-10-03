extends GutTest


func test_new_final_stats_have_a_zero_breakdown_for_every_stat() -> void:
	var final_stats := FinalStats.new()

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		var breakdown := final_stats.get_breakdown(stat_key)
		assert_not_null(breakdown, Stats.get_key_name(stat_key))
		assert_eq(breakdown.total, 0.0, Stats.get_key_name(stat_key))


func test_set_breakdown_writes_the_field_of_exactly_that_stat() -> void:
	for changed_key: Stats.StatKey in Stats.StatKey.values():
		var final_stats := FinalStats.new()
		var changed_breakdown := StatBreakdown.create(1.0, 2.0, 0.0, 3.0)

		final_stats.set_breakdown(changed_key, changed_breakdown)

		for stat_key: Stats.StatKey in Stats.StatKey.values():
			var is_changed := stat_key == changed_key
			assert_eq(
				final_stats.get_breakdown(stat_key) == changed_breakdown,
				is_changed,
				Stats.get_key_name(changed_key)
			)


func test_named_fields_match_the_stat_keys() -> void:
	var final_stats := FinalStats.new()

	assert_same(final_stats.max_hp, final_stats.get_breakdown(Stats.StatKey.MAX_HP))
	assert_same(final_stats.hp_regen, final_stats.get_breakdown(Stats.StatKey.HP_REGEN))
	assert_same(final_stats.attack_damage, final_stats.get_breakdown(Stats.StatKey.ATTACK_DAMAGE))
	assert_same(final_stats.move_speed, final_stats.get_breakdown(Stats.StatKey.MOVE_SPEED))
	assert_same(final_stats.crit_chance, final_stats.get_breakdown(Stats.StatKey.CRIT_CHANCE))
	assert_same(final_stats.crit_damage, final_stats.get_breakdown(Stats.StatKey.CRIT_DAMAGE))
	assert_same(final_stats.lifesteal, final_stats.get_breakdown(Stats.StatKey.LIFESTEAL))
	assert_same(
		final_stats.cooldown_reduction, final_stats.get_breakdown(Stats.StatKey.COOLDOWN_REDUCTION)
	)


func test_two_final_stats_do_not_share_their_breakdowns() -> void:
	var first_stats := FinalStats.new()
	var second_stats := FinalStats.new()

	assert_ne(first_stats.max_hp, second_stats.max_hp)


func test_breakdown_create_keeps_all_four_values() -> void:
	var breakdown := StatBreakdown.create(100.0, 20.0, 0.0, 120.0)

	assert_eq(breakdown.base, 100.0)
	assert_eq(breakdown.flat_bonus, 20.0)
	assert_eq(breakdown.percent_bonus, 0.0)
	assert_eq(breakdown.total, 120.0)
