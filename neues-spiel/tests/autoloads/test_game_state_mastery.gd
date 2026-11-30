extends GameStateTestCase

# Neu (PRD Feuerball-Talentbaum 4.1, 4.3, 6, 7): Die Kills eines Laufs oder Kampfs gehen am Ende auf
# den Fortschritt der Talentbäume; eine Option wird gewählt oder für Gold umgeskillt; die Effekte
# der gewählten Optionen stehen für den Dungeon bereit. Echter Inhalt: Feuerball-Rang 1 ab 200
# Kills, Glutkraft (+10 % Schaden) oder Windfeuer (+15 % Geschosstempo).

const FIREBALL: StringName = &"fireball"


func _fireball_kills(kills: int) -> CombatRunTotals:
	return CombatRunTotals.create(
		0.0, kills, 0, 0, {FIREBALL: kills} as Dictionary[StringName, int]
	)


func _with_fireball(kills: int, chosen: Array[int] = []) -> SaveData:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		FIREBALL: AbilityMasteryProgress.create(FIREBALL, kills, chosen)
	}
	return SaveData.create_new(game_content).with_ability_mastery(mastery)


func test_the_kills_of_a_run_go_to_the_tree_of_their_ability_and_announce_it() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_combat_totals(_fireball_kills(120))
	game_state.record_combat_totals(_fireball_kills(90))

	assert_eq(game_state.get_mastery_progress(FIREBALL).total_kills, 210)
	assert_signal_emit_count(game_state, "mastery_changed", 2)


func test_a_run_without_ability_kills_leaves_the_trees_alone() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_combat_totals(CombatRunTotals.create(10.0, 4))

	assert_eq(game_state.get_mastery_progress(FIREBALL).total_kills, 0)
	assert_signal_not_emitted(game_state, "mastery_changed")


## Wählt eine Option zu den gespeicherten dazu und bestätigt.
func _choose(rank_index: int, option_index: int) -> Outcome:
	var draft := game_state.get_mastery_progress(FIREBALL).with_choice(rank_index, option_index)
	return game_state.confirm_mastery_choices(FIREBALL, draft.chosen_option_indices)


func test_deselecting_costs_gold_so_that_it_is_no_free_respec() -> void:
	start_with(_with_gold(_with_fireball(250, [0] as Array[int]), 5))

	assert_true(_choose(0, AbilityMasteryProgress.NOT_CHOSEN).is_ok)
	assert_true(_choose(0, 1).is_ok)

	assert_eq(game_state.get_gold_amount(), 5 - game_content.mastery.respec_gold_cost)


func test_every_switched_rank_costs_except_the_ones_cut_off_by_it() -> void:
	start_with(_with_gold(_with_fireball(2000, [0, 1, 1] as Array[int]), 5))
	var cost := game_content.mastery.respec_gold_cost

	# Weitschuss -> Versengen und Ruhige Hand -> Zunder: Ruhige Hand bliebe erreichbar, kostet also.
	game_state.confirm_mastery_choices(FIREBALL, [0, 0, 0] as Array[int])
	assert_eq(game_state.get_gold_amount(), 5 - 2 * cost)
	# Glutkraft -> Windfeuer schneidet Versengen und Zunder ab: nur ein Rang kostet.
	game_state.confirm_mastery_choices(FIREBALL, [1, 2, 2] as Array[int])

	assert_eq(game_state.get_gold_amount(), 5 - 3 * cost)
	assert_eq(
		game_state.get_mastery_progress(FIREBALL).chosen_option_indices, [1, 2, 2] as Array[int]
	)


func test_one_forbidden_choice_rejects_all() -> void:
	start_with(_with_fireball(1000))

	var outcome := game_state.confirm_mastery_choices(FIREBALL, [0, 2] as Array[int])

	assert_eq(outcome.code, ErrorCodes.MASTERY_NOT_CONNECTED)
	assert_eq(game_state.get_mastery_progress(FIREBALL).get_chosen_option_index(0), -1)
	assert_not_saved()


func test_an_unlocked_option_is_chosen_announced_and_saved() -> void:
	start_with(_with_fireball(200))

	var outcome := _choose(0, 1)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(game_state.get_mastery_progress(FIREBALL).get_chosen_option_index(0), 1)
	assert_signal_emit_count(game_state, "mastery_changed", 1)
	assert_saved_once()


func _with_gold(save: SaveData, gold: int) -> SaveData:
	return save.with_meta_progression(save.meta_progression.with_economy(EconomyState.create(gold)))


func test_choosing_again_costs_gold_and_keeps_the_kills() -> void:
	start_with(_with_gold(_with_fireball(250, [0] as Array[int]), 5))

	assert_true(_choose(0, 1).is_ok)

	var progress := game_state.get_mastery_progress(FIREBALL)
	assert_eq(progress.get_chosen_option_index(0), 1)
	assert_eq(progress.total_kills, 250)
	assert_eq(game_state.get_gold_amount(), 5 - game_content.mastery.respec_gold_cost)


func test_the_first_choice_is_free() -> void:
	start_with(_with_fireball(250))

	assert_true(_choose(0, 1).is_ok)
	assert_eq(game_state.get_gold_amount(), 0)


func test_without_enough_gold_the_choice_stays() -> void:
	start_with(_with_fireball(250, [0] as Array[int]))

	var outcome := _choose(0, 1)

	assert_eq(outcome.code, ErrorCodes.MASTERY_NOT_ENOUGH_GOLD)
	assert_eq(game_state.get_mastery_progress(FIREBALL).get_chosen_option_index(0), 0)
	assert_not_saved()


func test_the_next_choice_after_a_cut_off_way_is_free() -> void:
	start_with(_with_gold(_with_fireball(1000, [0, 0] as Array[int]), 1))

	_choose(0, 1)
	var outcome := _choose(1, 2)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.get_gold_amount(), 0)


func test_a_locked_rank_is_rejected_without_effect() -> void:
	start_with(_with_fireball(199))

	var outcome := _choose(0, 0)

	assert_eq(outcome.code, ErrorCodes.MASTERY_RANK_LOCKED)
	assert_eq(game_state.get_mastery_progress(FIREBALL).get_chosen_option_index(0), -1)
	assert_signal_not_emitted(game_state, "mastery_changed")
	assert_not_saved()


func test_an_ability_without_a_tree_is_rejected() -> void:
	start_with(_with_fireball(5000))

	assert_eq(
		game_state.confirm_mastery_choices(&"firewave", [0] as Array[int]).code,
		ErrorCodes.MASTERY_UNKNOWN_TREE
	)


func test_without_a_game_nothing_can_be_chosen() -> void:
	assert_eq(_choose(0, 0).code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_eq(game_state.get_mastery_progress(FIREBALL).total_kills, 0)
	assert_eq(game_state.get_mastery_effects(FIREBALL), [] as Array[AbilityUpgradeEffect])


func test_the_effects_are_those_of_the_chosen_options() -> void:
	start_with(_with_fireball(200, [1] as Array[int]))

	var effects := game_state.get_mastery_effects(FIREBALL)

	assert_eq(effects.size(), 1)
	assert_eq((effects[0] as ProjectileSpeedBonusEffect).percent, 15.0)
	assert_eq(game_state.get_mastery_effects(&"firewave"), [] as Array[AbilityUpgradeEffect])


func test_the_chosen_nodes_are_available_for_the_player_power() -> void:
	start_with(_with_fireball(200, [1] as Array[int]))

	var nodes := game_state.get_mastery_nodes(FIREBALL)

	assert_eq(nodes.size(), 1)
	assert_eq(nodes[0].id, &"fireball_windfeuer")
	assert_eq(game_state.get_mastery_nodes(&"firewave"), [] as Array[MasteryNodeDef])


func test_the_report_names_the_kills_of_the_run_and_a_new_rank() -> void:
	start_with(_with_fireball(150))
	game_state.record_combat_totals(_fireball_kills(60))

	var report := game_state.build_mastery_report(FIREBALL, 150)

	assert_eq(report.ability_name, "Feuerball")
	assert_eq(report.kills_gained, 60)
	assert_eq(report.total_kills, 210)
	assert_eq(report.new_rank, 1)
	assert_null(game_state.build_mastery_report(&"firewave", 0), "ohne Baum kein Bericht")


func test_both_resets_clear_the_mastery() -> void:
	start_with(_with_fireball(1234, [0] as Array[int]))
	game_state.reset_progress()
	assert_eq(game_state.get_mastery_progress(FIREBALL).total_kills, 0, "zurücksetzen")
	assert_eq(game_state.get_mastery_progress(FIREBALL).get_chosen_option_index(0), -1)

	start_with(_with_fireball(1234, [0] as Array[int]))
	game_state.restart_keeping_records()

	assert_eq(game_state.get_mastery_progress(FIREBALL).total_kills, 0, "neu anfangen")
	assert_eq(game_state.get_mastery_progress(FIREBALL).get_chosen_option_index(0), -1)


func test_the_dev_tools_add_kills_and_reset_a_tree() -> void:
	start_with(_with_fireball(10, [1] as Array[int]))

	game_state.debug_add_mastery_kills(FIREBALL, 300)
	assert_eq(game_state.get_mastery_progress(FIREBALL).total_kills, 310)
	game_state.debug_reset_mastery(FIREBALL)

	assert_eq(game_state.get_mastery_progress(FIREBALL).total_kills, 0)
	assert_eq(game_state.get_mastery_progress(FIREBALL).get_chosen_option_index(0), -1)
	assert_signal_emit_count(game_state, "mastery_changed", 2)


func test_the_chosen_node_ids_include_the_master_card_once_it_is_chosen() -> void:
	start_with(_with_fireball(15000, [0, 0, 0, 0, 0, 1, 1, 0] as Array[int]))

	assert_eq(
		game_state.get_chosen_mastery_node_ids(),
		(
			[
				&"fireball_glutkraft",
				&"fireball_versengen",
				&"fireball_zunder",
				&"fireball_brand",
				&"fireball_lauffeuer",
				&"fireball_splitterglut",
				&"fireball_suchsplitter",
				&"fireball_meisterkarte",
			]
			as Array[StringName]
		)
	)
