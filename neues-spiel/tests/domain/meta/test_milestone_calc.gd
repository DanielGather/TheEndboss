extends GutTest

# Neu (PRD Account-Meilensteine 4.1, 4.2, 4.5, 5, 9): Gesamt-Kills, erreichte Meilensteine und
# Punkte, freie Punkte nach dem Verteilen, die Boni der verteilten Punkte und die Reset-Regel.
# Meilensteine im Test: 10 Kills 1 Punkt, 50 Kills 1 Punkt, 200 Kills 2 Punkte.


func _config() -> MilestoneConfig:
	var config := MilestoneConfig.new()
	for entry: Array[int] in [[10, 1], [50, 1], [200, 2]] as Array[Array]:
		var milestone := MilestoneDef.new()
		milestone.required_kills = entry[0]
		milestone.points_awarded = entry[1]
		config.milestones.append(milestone)
	return config


func _pool() -> MetaBonusPoolConfig:
	var pool := MetaBonusPoolConfig.new()
	for entry: Array in [[Stats.StatKey.ATTACK_DAMAGE, 0.1], [Stats.StatKey.MAX_HP, 50.0]]:
		var bonus := MetaBonusDef.new()
		bonus.stat = entry[0]
		bonus.value_per_point = entry[1]
		pool.bonuses.append(bonus)
	return pool


func _points(attack: int, hp: int = 0) -> Dictionary[Stats.StatKey, int]:
	return {Stats.StatKey.ATTACK_DAMAGE: attack, Stats.StatKey.MAX_HP: hp}


func test_the_kill_count_grows_by_every_run_and_never_sinks() -> void:
	assert_eq(AccountKillTracker.add_kills(100, 25), 125)
	assert_eq(AccountKillTracker.add_kills(100, 0), 100, "ein Lauf ohne Kills")


func test_no_points_below_the_first_milestone() -> void:
	assert_eq(MilestoneCalc.points_earned(9, _config()), 0)
	assert_eq(MilestoneCalc.reached_count(9, _config()), 0)


func test_a_milestone_counts_exactly_on_its_threshold() -> void:
	assert_eq(MilestoneCalc.points_earned(10, _config()), 1)
	assert_eq(MilestoneCalc.points_earned(50, _config()), 2)


func test_the_points_of_all_reached_milestones_add_up() -> void:
	assert_eq(MilestoneCalc.points_earned(100000, _config()), 4)
	assert_eq(MilestoneCalc.reached_count(100000, _config()), 3)


func test_available_points_are_earned_minus_invested_and_survive_moving_points() -> void:
	var state := MetaProgressionState.create(200, _points(1, 2))
	assert_eq(MilestoneCalc.get_available_points(state, _config()), 1)

	var moved := state.with_invested(Stats.StatKey.MAX_HP, 0).with_invested(
		Stats.StatKey.ATTACK_DAMAGE, 3
	)

	assert_eq(MilestoneCalc.get_available_points(moved, _config()), 1, "nichts geht verloren")
	assert_eq(moved.get_invested_total(), 3)


func test_more_invested_than_earned_leaves_no_negative_points() -> void:
	var state := MetaProgressionState.create(10, _points(3))

	assert_eq(MilestoneCalc.get_available_points(state, _config()), 0)


func test_the_next_milestones_and_the_way_to_the_next() -> void:
	var config := _config()

	assert_eq(MilestoneCalc.get_next(30, config).required_kills, 50)
	assert_almost_eq(MilestoneCalc.get_fraction_to_next(30, config), 0.5, 0.0001, "von 10 bis 50")
	assert_eq(MilestoneCalc.get_upcoming(30, config, 5).size(), 2)
	assert_null(MilestoneCalc.get_next(200, config))
	assert_eq(MilestoneCalc.get_fraction_to_next(200, config), 1.0)
	assert_almost_eq(MilestoneCalc.get_fraction_to_next(5, config), 0.5, 0.0001, "von 0 bis 10")


func test_the_bonus_is_points_times_value_per_point() -> void:
	var bonus := MetaBonusCalc.compute_bonus(_points(12, 2), _pool())

	assert_almost_eq(bonus.attack_damage, 1.2, 0.0001)
	assert_almost_eq(bonus.max_hp, 100.0, 0.0001)
	assert_eq(bonus.move_speed, 0.0, "ohne Punkte 0")


func test_points_on_a_stat_without_bonus_give_nothing() -> void:
	var points: Dictionary[Stats.StatKey, int] = {Stats.StatKey.MOVE_SPEED: 5}

	assert_eq(MetaBonusCalc.compute_bonus(points, _pool()).move_speed, 0.0)


func test_the_state_drops_empty_entries_and_counts_missing_ones_as_zero() -> void:
	var state := MetaProgressionState.create(5, _points(0, 1))

	assert_false(state.invested_points.has(Stats.StatKey.ATTACK_DAMAGE))
	assert_eq(state.get_invested(Stats.StatKey.CRIT_CHANCE), 0)
	assert_eq(state.with_kill_count(9).get_invested(Stats.StatKey.MAX_HP), 1)


func test_the_resets_follow_their_flags() -> void:
	var state := MetaProgressionState.create(500, _points(2))
	var config := MetaProgressionResetConfig.new()

	assert_eq(MetaProgressionReset.on_soft_reset(state, config), state)
	assert_eq(MetaProgressionReset.on_hard_reset(state, config), state)
	config.milestones_survive_soft_reset = false
	config.milestones_survive_hard_reset = false
	assert_eq(MetaProgressionReset.on_soft_reset(state, config).total_kill_count, 0)
	assert_eq(MetaProgressionReset.on_hard_reset(state, config).get_invested_total(), 0)
