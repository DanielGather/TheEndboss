extends GutTest

# Neu (PRD Talentbäume der Zauber 4, Etappe 1): Jeder Zauber hat seinen eigenen Baum. Die Kills
# eines Laufs landen je Zauber in dessen Fortschritt und schalten nur dessen Ränge frei; der
# Feuerball bleibt, wie er war. Bäume aus `MasteryFixture` (Rang 1 ab 200, Rang 2 ab 1000 Kills).


func _fireball_tree() -> AbilityMasteryTreeDef:
	return MasteryFixture.build_tree()


func _chain_tree() -> AbilityMasteryTreeDef:
	return MasteryFixture.build_tree_for(AbilityHit.SOURCE_CHAIN_LIGHTNING, "chain_")


func _kills(
	by_spell: Dictionary[StringName, int]
) -> Dictionary[StringName, AbilityMasteryProgress]:
	var empty: Dictionary[StringName, AbilityMasteryProgress] = {}
	return MasteryCalc.add_kills(empty, by_spell)


func test_kills_of_each_spell_unlock_only_the_ranks_of_its_own_tree() -> void:
	var run_kills: Dictionary[StringName, int] = {
		AbilityHit.SOURCE_FIREBALL: 250, AbilityHit.SOURCE_CHAIN_LIGHTNING: 1200
	}

	var mastery := _kills(run_kills)

	assert_eq(MasteryCalc.ranks_unlocked(mastery[&"fireball"], _fireball_tree()), 1)
	assert_eq(MasteryCalc.ranks_unlocked(mastery[&"chain_lightning"], _chain_tree()), 2)
	assert_false(mastery.has(AbilityHit.SOURCE_PULSE), "ohne Kills kein Eintrag")


func test_the_chosen_talents_of_a_spell_work_only_in_its_own_tree() -> void:
	var chain := AbilityMasteryProgress.create(AbilityHit.SOURCE_CHAIN_LIGHTNING, 1200, [1])
	var fireball := AbilityMasteryProgress.create(AbilityHit.SOURCE_FIREBALL, 0)

	var chain_effects := MasteryCalc.active_effects(chain, _chain_tree())

	assert_eq(chain_effects.size(), 2, "b (+20 %) und der einzige Knoten c (+30 %)")
	assert_eq((chain_effects[0] as DamageBonusEffect).percent, 20.0)
	assert_eq(MasteryCalc.active_effects(fireball, _fireball_tree()).size(), 0)


func test_the_report_names_the_spell_and_its_new_rank() -> void:
	var tree := _chain_tree()
	tree.display_name = "Kettenblitz"

	var report := MasteryRunReport.create(tree, 150, 1100)

	assert_eq(report.ability_name, "Kettenblitz")
	assert_eq(report.kills_gained, 950)
	assert_eq(report.new_rank, 2)


func test_the_chosen_nodes_of_all_trees_open_their_master_cards() -> void:
	var fireball := AbilityMasteryProgress.create(AbilityHit.SOURCE_FIREBALL, 1000, [0])
	var chain := AbilityMasteryProgress.create(AbilityHit.SOURCE_CHAIN_LIGHTNING, 1000, [1])
	var chosen := MasteryCalc.chosen_node_ids(fireball, _fireball_tree())
	chosen.append_array(MasteryCalc.chosen_node_ids(chain, _chain_tree()))

	assert_eq(chosen, [&"a", &"c", &"chain_b", &"chain_c"] as Array[StringName])
