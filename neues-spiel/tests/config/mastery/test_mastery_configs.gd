extends GutTest

# Neu (PRD Feuerball-Talentbaum 4.2, 4.5, 8.2): die Configs der Talentbäume prüfen sich selbst
# (Regel 8), und alle .tres im Ordner der Talente sind gültig.

const MASTERY_DIR: String = "res://src/config/mastery"
const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"


func _node(node_id: StringName) -> MasteryNodeDef:
	var node := MasteryNodeDef.new()
	node.id = node_id
	node.display_name = "Knoten"
	node.description = "Beschreibung"
	node.icon = "🔥"
	var effect := DamageBonusEffect.new()
	effect.percent = 10.0
	node.effects = [effect] as Array[AbilityUpgradeEffect]
	return node


func _rank(required_kills: int, node_ids: Array[StringName]) -> MasteryRankDef:
	var rank := MasteryRankDef.new()
	rank.required_kills = required_kills
	for node_id in node_ids:
		rank.options.append(_node(node_id))
	return rank


func _layout(option_counts: Array[int]) -> MasteryGlyphLayout:
	var layout := MasteryGlyphLayout.new()
	for option_count in option_counts:
		var positions := PackedVector2Array()
		for option_index in option_count:
			positions.append(Vector2(0.5, 0.5))
		layout.positions.append(positions)
	return layout


func _tree() -> AbilityMasteryTreeDef:
	var tree := AbilityMasteryTreeDef.new()
	tree.ability_id = &"fireball"
	tree.display_name = "Feuerball"
	tree.ranks = (
		[
			_rank(200, [&"a", &"b"] as Array[StringName]),
			_rank(1000, [&"c", &"d", &"e"] as Array[StringName]),
		]
		as Array[MasteryRankDef]
	)
	tree.glyph_layout = _layout([2, 3] as Array[int])
	return tree


func test_a_complete_tree_is_valid() -> void:
	assert_eq(_tree().validate(), [] as Array[String])


func test_a_tree_needs_its_ability_a_name_and_ranks() -> void:
	var tree := _tree()
	tree.ability_id = &""
	tree.display_name = ""
	tree.ranks = [] as Array[MasteryRankDef]

	var problems := tree.validate()

	assert_true(problems.has("ability_id fehlt."))
	assert_true(problems.has("display_name fehlt."))
	assert_true(problems.has("ranks fehlt (mindestens ein Rang)."))


func test_the_kill_thresholds_must_rise_from_rank_to_rank() -> void:
	var tree := _tree()
	tree.ranks[1].required_kills = 200

	assert_true(
		tree.validate().has("ranks[1]: required_kills muss größer sein als im Rang davor (200).")
	)


func test_node_ids_are_unique_across_the_whole_tree() -> void:
	var tree := _tree()
	tree.ranks[1].options[0].id = &"a"

	assert_true(tree.validate().has('Knoten-ID "a" kommt mehrfach vor.'))


func test_the_layout_needs_one_position_per_option() -> void:
	var tree := _tree()
	tree.glyph_layout = _layout([2, 2] as Array[int])

	assert_true(tree.validate().has("glyph_layout: Rang 2 hat 2 Positionen, aber 3 Optionen."))


func test_a_tree_without_a_layout_is_rejected() -> void:
	var tree := _tree()
	tree.glyph_layout = null

	assert_true(tree.validate().has("glyph_layout fehlt."))


func test_a_rank_has_one_to_four_options_and_needs_kills() -> void:
	var empty_rank := _rank(0, [] as Array[StringName])
	var crowded_rank := _rank(100, [&"a", &"b", &"c", &"d", &"e"] as Array[StringName])

	assert_true(empty_rank.validate().has("required_kills muss größer als 0 sein (ist 0)."))
	assert_true(empty_rank.validate().has("options braucht 1 bis 4 Einträge (sind 0)."))
	assert_true(crowded_rank.validate().has("options braucht 1 bis 4 Einträge (sind 5)."))


func test_a_node_needs_id_texts_icon_and_valid_effects() -> void:
	var node := MasteryNodeDef.new()
	var broken_effect := DamageBonusEffect.new()
	node.effects = [broken_effect] as Array[AbilityUpgradeEffect]

	var problems := node.validate()

	assert_true(problems.has("id fehlt."))
	assert_true(problems.has("display_name fehlt."))
	assert_true(problems.has("description fehlt."))
	assert_true(problems.has("icon fehlt."))
	assert_eq(problems.size(), 5)
	assert_true(problems[4].begins_with("effects[0]: "), "der kaputte Effekt meldet sich mit")

	node.effects = [] as Array[AbilityUpgradeEffect]
	assert_eq(node.validate().size(), 4, "ohne Effekt gültig (der Knoten der Meisterkarte)")


func test_the_power_factors_of_a_node_must_be_positive() -> void:
	var node := MasteryFixture.build_node(&"a", 10.0)
	assert_eq(node.power_dps_factor, 1.0, "Standard: keine Schätzung")
	assert_eq(node.power_ehp_factor, 1.0)

	node.power_dps_factor = 0.0
	node.power_ehp_factor = -1.0

	assert_true(
		node.validate().has("power_dps_factor muss endlich und größer als 0 sein (ist 0.0).")
	)
	assert_true(
		node.validate().has("power_ehp_factor muss endlich und größer als 0 sein (ist -1.0).")
	)


func test_glyph_positions_lie_inside_the_glyph() -> void:
	var layout := _layout([1] as Array[int])
	layout.positions[0][0] = Vector2(1.2, -0.1)

	assert_true(layout.validate().has("positions[0][0] muss zwischen (0, 0) und (1, 1) liegen."))


func test_requirements_lie_in_the_rank_before() -> void:
	var tree := _tree()
	tree.ranks[1].options[0].required_node_ids = [&"a"] as Array[StringName]
	assert_eq(tree.validate(), [] as Array[String])

	tree.ranks[1].options[0].required_node_ids = [&"d"] as Array[StringName]
	assert_eq(
		tree.validate(), ['"c" verlangt "d", das nicht im Rang davor liegt.'] as Array[String]
	)


func test_connections_join_two_existing_nodes() -> void:
	var layout := _layout([1] as Array[int])
	layout.placeholder_positions = PackedVector2Array([Vector2(0.5, 0.9)])
	layout.connections = [Vector2i(0, 1), Vector2i(1, 2)] as Array[Vector2i]
	assert_eq(layout.validate(), [] as Array[String])

	layout.connections = [Vector2i(1, 1), Vector2i(0, 3)] as Array[Vector2i]
	assert_eq(layout.validate().size(), 2)


func test_start_and_empty_slots_lie_inside_the_glyph() -> void:
	var layout := _layout([1] as Array[int])
	layout.root_position = Vector2(0.5, -0.1)
	layout.placeholder_positions = PackedVector2Array([Vector2(1.5, 0.5)])

	var problems := layout.validate()

	assert_true(problems.has("root_position muss zwischen (0, 0) und (1, 1) liegen."))
	assert_true(problems.has("placeholder_positions[0] muss zwischen (0, 0) und (1, 1) liegen."))


func test_the_pool_finds_a_tree_by_its_ability_and_rejects_duplicates() -> void:
	var pool := MasteryPoolConfig.new()
	pool.trees = [_tree()] as Array[AbilityMasteryTreeDef]

	assert_same(pool.get_tree(&"fireball"), pool.trees[0])
	assert_null(pool.get_tree(&"firewave"))
	assert_eq(pool.validate(), [] as Array[String])

	pool.trees.append(_tree())
	assert_true(pool.validate().has('trees: Fähigkeit "fireball" hat mehrere Bäume.'))


func test_every_tree_file_is_valid() -> void:
	var trees := ResourceScan.load_all_of_class(MASTERY_DIR, AbilityMasteryTreeDef)

	assert_gt(trees.size(), 0)
	for tree in trees:
		assert_eq(
			(tree as AbilityMasteryTreeDef).validate(), [] as Array[String], tree.resource_path
		)


func test_every_pool_file_is_valid() -> void:
	var pools := ResourceScan.load_all_of_class(MASTERY_DIR, MasteryPoolConfig)

	assert_gt(pools.size(), 0)
	for pool in pools:
		assert_eq((pool as MasteryPoolConfig).validate(), [] as Array[String], pool.resource_path)


func test_the_fireball_tree_starts_with_glutkraft_and_windfeuer_at_200_kills() -> void:
	var tree := (load(POOL_PATH) as MasteryPoolConfig).get_tree(AbilityHit.SOURCE_FIREBALL)
	var first_rank := tree.ranks[0]

	assert_eq(first_rank.required_kills, 200)
	assert_eq(first_rank.options[0].id, &"fireball_glutkraft")
	assert_eq((first_rank.options[0].effects[0] as DamageBonusEffect).percent, 10.0)
	assert_eq(first_rank.options[1].id, &"fireball_windfeuer")
	assert_eq((first_rank.options[1].effects[0] as ProjectileSpeedBonusEffect).percent, 15.0)


func test_the_game_content_carries_the_mastery_pool() -> void:
	var content := load("res://src/config/game_content.tres") as GameContent

	assert_not_null(content.mastery)
	assert_not_null(content.mastery.get_tree(AbilityHit.SOURCE_FIREBALL))
