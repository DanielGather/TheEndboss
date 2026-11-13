extends GutTest

# Neu (PRD Feuerball-Talentbaum 8.2): was der Talente-Screen aus dem Fortschritt zeigt, die
# Zustände der Knoten und den Weg zum nächsten Rang. Baum aus `MasteryFixture` (Rang 1 ab 200,
# Rang 2 ab 1000 mit nur einer Option).


func _tree() -> AbilityMasteryTreeDef:
	return MasteryFixture.build_tree()


func _progress(kills: int, chosen: Array[int] = []) -> AbilityMasteryProgress:
	return MasteryFixture.progress(kills, chosen)


func test_a_node_of_a_locked_rank_is_locked() -> void:
	assert_eq(
		MasteryCalc.get_node_state(_progress(199), _tree(), 0, 0), MasteryCalc.NodeState.LOCKED
	)


func test_without_a_choice_every_option_of_a_free_rank_is_available() -> void:
	var progress := _progress(200)

	assert_eq(MasteryCalc.get_node_state(progress, _tree(), 0, 0), MasteryCalc.NodeState.AVAILABLE)
	assert_eq(MasteryCalc.get_node_state(progress, _tree(), 0, 1), MasteryCalc.NodeState.AVAILABLE)


func test_the_chosen_option_is_chosen_and_the_other_an_alternative() -> void:
	var progress := _progress(200, [1] as Array[int])

	assert_eq(
		MasteryCalc.get_node_state(progress, _tree(), 0, 0), MasteryCalc.NodeState.ALTERNATIVE
	)
	assert_eq(MasteryCalc.get_node_state(progress, _tree(), 0, 1), MasteryCalc.NodeState.CHOSEN)


func test_the_only_option_of_a_free_rank_is_chosen() -> void:
	assert_eq(
		MasteryCalc.get_node_state(_progress(1000), _tree(), 1, 0), MasteryCalc.NodeState.CHOSEN
	)


func test_the_way_to_the_next_rank_counts_from_the_last_threshold() -> void:
	# Rang 2 ab 1000: von 200 aus 800 Kills, 340 fehlen noch.
	var progress := _progress(660)

	assert_eq(MasteryCalc.kills_to_next_rank(progress, _tree()), 340)
	assert_almost_eq(MasteryCalc.get_fraction_to_next_rank(progress, _tree()), 460.0 / 800.0, 1e-6)


func test_the_way_to_the_first_rank_starts_at_zero() -> void:
	assert_eq(MasteryCalc.kills_to_next_rank(_progress(50), _tree()), 150)
	assert_almost_eq(MasteryCalc.get_fraction_to_next_rank(_progress(50), _tree()), 0.25, 1e-6)


func test_after_the_last_rank_nothing_is_missing() -> void:
	var progress := _progress(9999)

	assert_eq(MasteryCalc.kills_to_next_rank(progress, _tree()), 0)
	assert_eq(MasteryCalc.get_fraction_to_next_rank(progress, _tree()), 1.0)
