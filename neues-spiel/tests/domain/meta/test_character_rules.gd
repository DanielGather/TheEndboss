extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.3, Etappe 1): Die Regeln der vergebenen Knoten werden in
# einem `CharacterRules` gesammelt. Seit Etappe 5 geben die neuen Cluster des echten Baums Regeln.


func _fixture_with_rules(
	notable_rule: PassiveRuleDef, keystone_rule: PassiveRuleDef
) -> PassiveTree:
	var config := PassiveTreeFixture.build_config()
	config.clusters[0].notable.description = "Testregel."
	config.clusters[0].notable.rules = [notable_rule] as Array[PassiveRuleDef]
	config.keystones[0].bonus.rules = [keystone_rule] as Array[PassiveRuleDef]
	return PassiveTree.build(config)


func test_empty_rules_have_no_rule() -> void:
	var rules := CharacterRules.create_empty()

	assert_true(rules.is_empty())
	assert_eq(rules.get_rules().size(), 0)


func test_the_rules_keep_their_order_and_cannot_be_changed_from_outside() -> void:
	var first := CharacterRulesFixture.MarkerRule.new()
	var second := CharacterRulesFixture.MarkerRule.new()
	var given: Array[PassiveRuleDef] = [first, second]
	var rules := CharacterRules.create(given)

	given.clear()
	rules.get_rules().clear()

	assert_false(rules.is_empty())
	assert_eq(rules.get_rules(), [first, second] as Array[PassiveRuleDef])


func test_the_rules_of_allocated_notables_and_keystones_are_collected() -> void:
	var notable_rule := CharacterRulesFixture.MarkerRule.new()
	var keystone_rule := CharacterRulesFixture.MarkerRule.new()
	var tree := _fixture_with_rules(notable_rule, keystone_rule)
	var allocated := tree.path_to(PackedStringArray(), "fire:notable")
	allocated.append_array(tree.path_to(allocated, "keystone:doppelfeuer"))

	var rules := PassiveAllocation.collect_rules(tree, allocated)

	assert_eq(rules.size(), 2)
	assert_true(rules.has(notable_rule))
	assert_true(rules.has(keystone_rule))


func test_rules_of_nodes_that_are_not_allocated_do_not_count() -> void:
	var tree := _fixture_with_rules(
		CharacterRulesFixture.MarkerRule.new(), CharacterRulesFixture.MarkerRule.new()
	)
	var allocated := tree.path_to(PackedStringArray(), "life:notable")

	assert_eq(PassiveAllocation.collect_rules(tree, allocated).size(), 0)


func test_only_the_new_clusters_of_the_real_tree_give_rules() -> void:
	# Seit Etappe 5: Gewitter (Schock länger), Großwild und Schwarmbrecher (Schaden nach Art des
	# Ziels) und der große Knoten von Schutzwall (Barriere lädt schneller). Seit Etappe 6 die sieben
	# neuen Schlüsselknoten hinter den neuen Clustern (dazu Raureif, Siechtum, Weitblick). Seit PRD
	# Zauber, Auslöser, Runenwörter Etappe 7 Herdenführer hinter Gefolge.
	var tree := PassiveTree.build(
		load("res://src/config/meta/passive_tree.tres") as PassiveTreeConfig
	)
	var clusters_with_rules: Dictionary[StringName, bool] = {}
	for node in tree.get_nodes():
		if not node.rules.is_empty():
			clusters_with_rules[node.cluster_id] = true

	var cluster_ids := PackedStringArray()
	for cluster_id: StringName in clusters_with_rules:
		cluster_ids.append(String(cluster_id))
	cluster_ids.sort()
	assert_eq(
		cluster_ids,
		PackedStringArray(
			[
				"gefolge",
				"gewitter",
				"grosswild",
				"raureif",
				"schutzwall",
				"schwarmbrecher",
				"siechtum",
				"weitblick"
			]
		)
	)
