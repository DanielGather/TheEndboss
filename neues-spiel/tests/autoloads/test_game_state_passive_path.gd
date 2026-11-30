extends GameStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 7.6, Etappe 7): Vergeben entlang des Wegs und die Wert-Vorschau im
# Spielzustand. Echter Baum: Zum großen Knoten "glut:notable" führen drei Wegknoten, vier kleine
# Knoten und er selbst (8 Punkte).


func _with_kills(kills: int, nodes: PackedStringArray = PackedStringArray()) -> SaveData:
	var save_data := SaveFixture.with_staff(SaveData.create_new(game_content), game_content)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_kill_count(kills).with_passive_nodes(nodes)
	)


func test_allocating_a_far_node_allocates_the_way_and_saves_once() -> void:
	start_with(_with_kills(100000))
	var points_before := game_state.get_available_passive_points()

	var outcome := game_state.allocate_passive_path("glut:notable")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.get_allocated_passive_nodes().size(), 8)
	assert_eq(game_state.get_allocated_passive_nodes()[-1], "glut:notable")
	assert_eq(game_state.get_available_passive_points(), points_before - 8)
	assert_saved_once()


func test_with_too_few_points_nothing_changes() -> void:
	# 20 Kills: Level 2, ein Punkt.
	start_with(_with_kills(20))

	var outcome := game_state.allocate_passive_path("glut:notable")

	assert_eq(outcome.code, ErrorCodes.PASSIVE_NO_POINTS)
	assert_eq(game_state.get_allocated_passive_nodes().size(), 0)
	assert_eq(repository.saved_documents.size(), 0)


func test_the_preview_says_what_a_node_would_change() -> void:
	start_with(_with_kills(100000))

	var attack_way := game_state.preview_passive_nodes(PackedStringArray(["way:start:glut:0"]))
	var life_way := game_state.preview_passive_nodes(PackedStringArray(["way:start:leben:0"]))

	assert_gt(attack_way.dps_change_percent, 0.0)
	assert_almost_eq(attack_way.ehp_change_percent, 0.0, 0.0001)
	assert_gt(life_way.ehp_change_percent, 0.0)
	assert_almost_eq(life_way.dps_change_percent, 0.0, 0.0001)
	assert_eq(game_state.get_allocated_passive_nodes().size(), 0, "die Vorschau vergibt nichts")


func test_the_preview_of_the_glass_cannon_shows_more_damage_and_less_life() -> void:
	var tree := PassiveTree.build(game_content.passive_tree)
	var to_keystone := tree.path_to(PackedStringArray(), "keystone:glaskanone")
	start_with(_with_kills(100000, to_keystone.slice(0, to_keystone.size() - 1)))

	var preview := game_state.preview_passive_nodes(PackedStringArray(["keystone:glaskanone"]))

	assert_gt(preview.dps_change_percent, 0.0)
	assert_lt(preview.ehp_change_percent, 0.0)


func test_without_a_game_the_preview_is_empty() -> void:
	assert_false(game_state.preview_passive_nodes(PackedStringArray(["start"])).has_change())
