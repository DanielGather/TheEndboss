extends GutTest

# Neu (PRD Feuerball-Talentbaum 4.3, 4.4, 6, 7): der Fortschritt einer Fähigkeit (Kills, gewählte
# Optionen) und was daraus folgt: freigeschaltete Ränge, wirksame Effekte, ob eine Wahl gilt.
# Baum aus `MasteryFixture`. Zustände der Knoten: test_mastery_calc_screen.gd.


func _tree() -> AbilityMasteryTreeDef:
	return MasteryFixture.build_tree()


func _progress(kills: int, chosen: Array[int] = []) -> AbilityMasteryProgress:
	return MasteryFixture.progress(kills, chosen)


func _percents(effects: Array[AbilityUpgradeEffect]) -> Array[float]:
	var percents: Array[float] = []
	for effect in effects:
		percents.append((effect as DamageBonusEffect).percent)
	return percents


# Fortschritt


func test_a_new_progress_has_no_kills_and_no_choice() -> void:
	var progress := AbilityMasteryProgress.create_empty(&"fireball")

	assert_eq(progress.ability_id, &"fireball")
	assert_eq(progress.total_kills, 0)
	assert_eq(progress.get_chosen_option_index(0), AbilityMasteryProgress.NOT_CHOSEN)


func test_kills_add_up_and_the_old_progress_stays() -> void:
	var before := _progress(150, [1] as Array[int])

	var after := before.with_added_kills(60)

	assert_eq(after.total_kills, 210)
	assert_eq(after.get_chosen_option_index(0), 1, "die Wahl bleibt")
	assert_eq(before.total_kills, 150)


func test_a_choice_on_a_later_rank_leaves_the_earlier_ones_unchosen() -> void:
	var progress := _progress(5000).with_choice(2, 1)

	assert_eq(progress.chosen_option_indices, [-1, -1, 1] as Array[int])
	assert_eq(progress.get_chosen_option_index(5), AbilityMasteryProgress.NOT_CHOSEN)


func test_changing_a_choice_keeps_the_kills() -> void:
	var progress := _progress(300, [0] as Array[int]).with_choice(0, 1)

	assert_eq(progress.get_chosen_option_index(0), 1)
	assert_eq(progress.total_kills, 300)


# Ränge und Effekte


func test_below_the_first_threshold_no_rank_is_unlocked() -> void:
	assert_eq(MasteryCalc.ranks_unlocked(_progress(199), _tree()), 0)


func test_each_threshold_unlocks_its_rank() -> void:
	assert_eq(MasteryCalc.ranks_unlocked(_progress(200), _tree()), 1)
	assert_eq(MasteryCalc.ranks_unlocked(_progress(999), _tree()), 1)
	assert_eq(MasteryCalc.ranks_unlocked(_progress(1000), _tree()), 2)


func test_an_unlocked_rank_without_a_choice_has_no_effect() -> void:
	assert_eq(
		MasteryCalc.active_effects(_progress(500), _tree()), [] as Array[AbilityUpgradeEffect]
	)


func test_only_the_chosen_option_works() -> void:
	var effects := MasteryCalc.active_effects(_progress(500, [1] as Array[int]), _tree())

	assert_eq(_percents(effects), [20.0] as Array[float])


func test_a_rank_with_one_option_works_as_soon_as_it_is_unlocked() -> void:
	var effects := MasteryCalc.active_effects(_progress(1000, [0] as Array[int]), _tree())

	assert_eq(_percents(effects), [10.0, 30.0] as Array[float])
	assert_eq(MasteryCalc.get_chosen_node(_progress(1000), _tree(), 1).id, &"c")


func test_the_chosen_nodes_are_listed_from_rank_one_upwards() -> void:
	var nodes := MasteryCalc.chosen_nodes(_progress(1000, [1] as Array[int]), _tree())

	assert_eq(nodes.map(func(node: MasteryNodeDef) -> StringName: return node.id), [&"b", &"c"])
	assert_eq(MasteryCalc.chosen_nodes(_progress(500), _tree()), [] as Array[MasteryNodeDef])


func test_a_choice_on_a_locked_rank_or_out_of_range_has_no_effect() -> void:
	var locked := _progress(100, [0] as Array[int])
	var out_of_range := _progress(500, [7] as Array[int])

	assert_eq(MasteryCalc.active_effects(locked, _tree()), [] as Array[AbilityUpgradeEffect])
	assert_eq(MasteryCalc.active_effects(out_of_range, _tree()), [] as Array[AbilityUpgradeEffect])
	assert_null(MasteryCalc.get_chosen_node(out_of_range, _tree(), 0))


# Wahl prüfen


func test_an_unlocked_option_can_be_chosen() -> void:
	assert_true(MasteryCalc.check_choice(_progress(200), _tree(), 0, 1).is_ok)


func test_a_locked_rank_cannot_be_chosen() -> void:
	var outcome := MasteryCalc.check_choice(_progress(199), _tree(), 0, 0)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.MASTERY_RANK_LOCKED)


func test_an_unknown_rank_or_option_cannot_be_chosen() -> void:
	var progress := _progress(5000)

	assert_eq(
		MasteryCalc.check_choice(progress, _tree(), 0, 2).code, ErrorCodes.MASTERY_UNKNOWN_OPTION
	)
	assert_eq(
		MasteryCalc.check_choice(progress, _tree(), 2, 0).code, ErrorCodes.MASTERY_UNKNOWN_OPTION
	)
	assert_eq(
		MasteryCalc.check_choice(progress, _tree(), -1, 0).code, ErrorCodes.MASTERY_UNKNOWN_OPTION
	)


# Voraussetzungen: c (Rang 2) verlangt a


func _connected_tree() -> AbilityMasteryTreeDef:
	var tree := _tree()
	tree.ranks[1].options[0].required_node_ids = [&"a"] as Array[StringName]
	return tree


func test_a_node_is_only_reachable_through_a_chosen_node_before_it() -> void:
	var tree := _connected_tree()

	assert_true(MasteryCalc.is_reachable(_progress(1000, [0] as Array[int]), tree, 1, 0))
	assert_false(MasteryCalc.is_reachable(_progress(1000, [1] as Array[int]), tree, 1, 0))
	assert_false(MasteryCalc.is_reachable(_progress(1000), tree, 1, 0))


func test_an_unreachable_node_cannot_be_chosen() -> void:
	var outcome := MasteryCalc.check_choice(
		_progress(1000, [1] as Array[int]), _connected_tree(), 1, 0
	)

	assert_eq(outcome.code, ErrorCodes.MASTERY_NOT_CONNECTED)


func test_choosing_another_way_switches_the_later_talents_off_and_back_on() -> void:
	var tree := _connected_tree()
	var other_way := _progress(1000, [1, 0] as Array[int])

	assert_eq(MasteryCalc.chosen_node_ids(other_way, tree), [&"b"] as Array[StringName])
	assert_eq(MasteryCalc.get_node_state(other_way, tree, 1, 0), MasteryCalc.NodeState.UNREACHABLE)
	assert_eq(
		MasteryCalc.chosen_node_ids(other_way.with_choice(0, 0), tree),
		[&"a", &"c"] as Array[StringName]
	)


# Kills gutschreiben


func test_kills_of_a_run_are_added_per_ability_and_the_old_map_stays() -> void:
	var before: Dictionary[StringName, AbilityMasteryProgress] = {
		&"fireball": _progress(150, [1] as Array[int])
	}
	var run_kills: Dictionary[StringName, int] = {&"fireball": 60, &"firewave": 3, &"none": 0}

	var after := MasteryCalc.add_kills(before, run_kills)

	assert_eq(after[&"fireball"].total_kills, 210)
	assert_eq(after[&"fireball"].get_chosen_option_index(0), 1)
	assert_eq(after[&"firewave"].total_kills, 3, "auch ohne Baum gezählt, für spätere Bäume")
	assert_false(after.has(&"none"), "null Kills legen nichts an")
	assert_eq(before[&"fireball"].total_kills, 150)
