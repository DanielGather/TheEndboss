extends GameStateTestCase

# Neu (PRD Account-Meilensteine 4.1, 4.4, 5, 6.1): Jeder Kill eines Laufs oder Kampfs zählt auf die
# Gesamt-Kills, egal welche Fähigkeit; Punkte werden verteilt und kostenlos zurückgenommen; beide
# Reset-Knöpfe folgen den Flags der Config. Echter Inhalt: 10 Kills 1 Punkt, 50 Kills 1 Punkt, 200
# Kills 1 Punkt, 1000 Kills 2 Punkte.


func _with_meta(kills: int, points: Dictionary[Stats.StatKey, int] = {}) -> SaveData:
	return SaveData.create_new(game_content).with_meta_progression(
		MetaProgressionState.create(kills, points)
	)


func test_every_dungeon_kill_counts_whatever_the_ability() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_combat_totals(CombatRunTotals.create(10.0, 7))
	game_state.record_combat_totals(
		CombatRunTotals.create(0.0, 5, 0, 0, {&"fireball": 2} as Dictionary[StringName, int])
	)

	assert_eq(game_state.get_meta_progression().total_kill_count, 12)
	assert_signal_emit_count(game_state, "meta_progression_changed", 2)


func test_the_targets_of_a_boss_fight_count_but_not_for_the_dungeon_statistics() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_combat_totals(CombatRunTotals.create(100.0, 0, 1000, 0, {}, 3))

	assert_eq(game_state.get_meta_progression().total_kill_count, 3)
	assert_eq(game_state.save_data.account_stats.dungeon_kill_count, 0)


func test_a_run_without_kills_leaves_the_milestones_alone() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_combat_totals(CombatRunTotals.create(5.0, 0))

	assert_signal_not_emitted(game_state, "meta_progression_changed")


func test_a_free_point_goes_into_a_bonus_and_is_saved() -> void:
	start_with(_with_meta(60))
	assert_eq(game_state.get_available_milestone_points(), 2)

	var outcome := game_state.invest_milestone_point(Stats.StatKey.MAX_HP)

	assert_true(outcome.is_ok)
	assert_eq(game_state.get_meta_progression().get_invested(Stats.StatKey.MAX_HP), 1)
	assert_eq(game_state.get_available_milestone_points(), 1)
	assert_saved_once()
	assert_signal_emitted(game_state, "meta_progression_changed")


func test_without_a_free_point_nothing_is_invested() -> void:
	start_with(_with_meta(9))
	var before := game_state.save_data

	assert_rejected_without_effect(
		game_state.invest_milestone_point(Stats.StatKey.MAX_HP),
		ErrorCodes.MILESTONE_NO_POINTS,
		before
	)


func test_a_point_is_withdrawn_for_free_and_is_free_again() -> void:
	var points: Dictionary[Stats.StatKey, int] = {Stats.StatKey.ATTACK_DAMAGE: 2}
	start_with(_with_meta(60, points))
	assert_eq(game_state.get_available_milestone_points(), 0)

	assert_true(game_state.withdraw_milestone_point(Stats.StatKey.ATTACK_DAMAGE).is_ok)

	assert_eq(game_state.get_meta_progression().get_invested(Stats.StatKey.ATTACK_DAMAGE), 1)
	assert_eq(game_state.get_available_milestone_points(), 1)
	assert_eq(game_state.get_meta_progression().total_kill_count, 60, "die Kills bleiben")


func test_an_empty_bonus_or_a_stat_without_bonus_is_rejected() -> void:
	start_with(_with_meta(60))
	var before := game_state.save_data

	assert_rejected_without_effect(
		game_state.withdraw_milestone_point(Stats.StatKey.MAX_HP),
		ErrorCodes.MILESTONE_NOTHING_INVESTED,
		before
	)
	assert_rejected_without_effect(
		game_state.invest_milestone_point(Stats.StatKey.LIFESTEAL),
		ErrorCodes.MILESTONE_UNKNOWN_BONUS,
		before
	)


func test_both_resets_keep_the_milestones_with_the_default_config() -> void:
	var points: Dictionary[Stats.StatKey, int] = {Stats.StatKey.ATTACK_DAMAGE: 1}
	start_with(_with_meta(60, points))

	game_state.restart_keeping_records()
	assert_eq(game_state.get_meta_progression().total_kill_count, 60)
	game_state.reset_progress()

	assert_eq(game_state.get_meta_progression().total_kill_count, 60)
	assert_eq(game_state.get_meta_progression().get_invested(Stats.StatKey.ATTACK_DAMAGE), 1)


func test_a_reset_empties_the_milestones_when_the_config_says_so() -> void:
	var original := game_content.meta_progression
	game_content.meta_progression = original.duplicate() as MetaProgressionConfig
	game_content.meta_progression.reset = MetaProgressionResetConfig.new()
	game_content.meta_progression.reset.milestones_survive_hard_reset = false
	start_with(_with_meta(60))

	game_state.reset_progress()
	var kills_after := game_state.get_meta_progression().total_kill_count
	game_content.meta_progression = original

	assert_eq(kills_after, 0)


func test_without_a_game_nothing_can_be_invested() -> void:
	assert_eq(
		game_state.invest_milestone_point(Stats.StatKey.MAX_HP).code,
		ErrorCodes.GAME_STATE_NOT_LOADED
	)
	assert_eq(game_state.get_meta_progression().total_kill_count, 0)


func test_an_invested_point_raises_the_final_value_and_announces_it() -> void:
	start_with(_with_meta(10))
	var hp_before := game_state.get_final_stats().max_hp.total

	game_state.invest_milestone_point(Stats.StatKey.MAX_HP)

	assert_almost_eq(game_state.get_final_stats().max_hp.total, hp_before + 50.0, 0.0001)
	assert_signal_emitted(game_state, "stats_changed")


func test_an_invested_point_raises_the_player_power() -> void:
	# PRD Balancing-Leiter 5.1: Meilensteine stecken über die Endwerte in der Spielerstärke.
	start_with(_with_meta(10))
	var reference := CharacterStats.compute_final_stats([], {}, game_content)
	var power_of := func() -> float:
		return (
			PlayerPower
			. compute(
				game_state.get_final_stats(),
				reference,
				game_content.dungeon.abilities.fireball,
				game_content.character_config,
				game_content.dungeon.power
			)
			. power
		)
	var power_before: float = power_of.call()

	game_state.invest_milestone_point(Stats.StatKey.ATTACK_DAMAGE)

	assert_gt(power_of.call(), power_before)
