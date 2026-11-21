extends GutTest

# Neu (Wunsch von Daniel vom 15.11.2026): der Passivbaum als Graph aus der Config. Start in der
# Mitte, je Gruppe Pfad, Ring um den großen Knoten und optional ein Schlüsselknoten; benachbarte
# Gruppen sind an ihren nächsten Ringknoten verbunden. Der echte Baum ist gültig.

var _tree: PassiveTree


func before_each() -> void:
	_tree = PassiveTreeFixture.build_tree()


func test_every_node_of_the_two_clusters_is_built() -> void:
	# Start + fire (2 Pfad, 3 Ring, groß, Schlüssel) + life (1 Pfad, 2 Ring, groß)
	assert_eq(_tree.get_nodes().size(), 1 + 7 + 4)
	assert_eq(_tree.find_node("start").kind, PassiveNode.Kind.START)
	assert_eq(_tree.find_node("fire:notable").kind, PassiveNode.Kind.NOTABLE)
	assert_eq(_tree.find_node("fire:keystone").kind, PassiveNode.Kind.KEYSTONE)
	assert_null(_tree.find_node("life:keystone"), "life hat keinen Schlüsselknoten")


func test_the_path_leads_from_the_start_to_the_first_ring_node() -> void:
	assert_true(_tree.are_linked("start", "fire:path:0"))
	assert_true(_tree.are_linked("fire:path:0", "fire:path:1"))
	assert_true(_tree.are_linked("fire:path:1", "fire:ring:0"))
	assert_false(_tree.are_linked("start", "fire:ring:0"))


func test_the_ring_is_a_chain_and_every_ring_node_reaches_the_notable() -> void:
	assert_true(_tree.are_linked("fire:ring:0", "fire:ring:1"))
	assert_true(_tree.are_linked("fire:ring:1", "fire:ring:2"))
	assert_false(_tree.are_linked("fire:ring:2", "fire:ring:0"), "kein geschlossener Ring")
	for index in 3:
		assert_true(_tree.are_linked("fire:ring:%d" % index, "fire:notable"))
	assert_true(_tree.are_linked("fire:notable", "fire:keystone"))


func test_the_layout_puts_the_cluster_in_its_direction() -> void:
	assert_eq(_tree.find_node("start").position, Vector2.ZERO)
	assert_almost_eq(
		_tree.find_node("fire:notable").position, Vector2(300.0, 0.0), Vector2.ONE * 0.01
	)
	assert_almost_eq(
		_tree.find_node("fire:ring:0").position,
		Vector2(250.0, 0.0),
		Vector2.ONE * 0.01,
		"zum Start"
	)
	assert_almost_eq(
		_tree.find_node("fire:keystone").position, Vector2(400.0, 0.0), Vector2.ONE * 0.01
	)
	assert_almost_eq(
		_tree.find_node("life:notable").position, Vector2(0.0, 300.0), Vector2.ONE * 0.01
	)


func test_neighbouring_clusters_are_linked_at_their_nearest_ring_nodes() -> void:
	var cross_links := 0
	for link in _tree.get_links():
		if link[0].get_slice(":", 0) != link[1].get_slice(":", 0) and not link.has("start"):
			cross_links += 1
	assert_eq(cross_links, 1, "zwei Gruppen: eine Verbindung (nicht doppelt)")


func test_small_nodes_carry_the_small_value_of_their_cluster() -> void:
	assert_eq(_tree.find_node("fire:path:0").stats.attack_damage, 0.1)
	assert_eq(_tree.find_node("fire:ring:2").stats.attack_damage, 0.1)
	assert_eq(_tree.find_node("life:ring:1").stats.max_hp, 5.0)
	assert_eq(_tree.find_node("fire:path:0").display_name, "Angriffsschaden")


func test_every_link_is_listed_once() -> void:
	var seen: Dictionary[String, bool] = {}
	for link in _tree.get_links():
		var key := "%s|%s" % [link[0], link[1]]
		assert_false(seen.has(key))
		seen[key] = true


func test_the_real_tree_is_valid_and_has_clusters() -> void:
	var config := _load_real_config()

	assert_eq(config.validate(), [] as Array[String])
	assert_gt(config.clusters.size(), 3)
	var tree := PassiveTree.build(config)
	var keystones := tree.get_nodes().filter(
		func(node: PassiveNode) -> bool: return node.kind == PassiveNode.Kind.KEYSTONE
	)
	assert_gt(keystones.size(), 0, "mindestens ein Schlüsselknoten")
	# Ein Feature für den Feuerball oder ein Tausch mit Prozent-Malus (Glaskanone, 15.11.2026).
	for keystone: PassiveNode in keystones:
		var has_trade_off := keystone.percent_stats.get_value(Stats.StatKey.MAX_HP) < 0.0
		assert_true(
			keystone.effects.size() > 0 or has_trade_off, "%s bringt ein Feature" % keystone.id
		)


# Neu (Härtung der Balancing-Leiter, 18.11.2026): Der Schlüsselknoten trägt die Schätzfaktoren
# seiner Gruppe für die Spielerstärke; andere Knoten zählen nichts extra.
func test_the_keystone_carries_the_power_factors_of_its_cluster() -> void:
	var config := PassiveTreeFixture.build_config()
	config.clusters[0].keystone_power_dps_factor = 1.2
	config.clusters[0].keystone_power_ehp_factor = 1.1

	var tree := PassiveTree.build(config)

	assert_eq(tree.find_node("fire:keystone").power_dps_factor, 1.2)
	assert_eq(tree.find_node("fire:keystone").power_ehp_factor, 1.1)
	assert_eq(tree.find_node("fire:notable").power_dps_factor, 1.0)
	assert_eq(tree.find_node("fire:ring:0").power_ehp_factor, 1.0)


func test_the_power_factors_of_a_keystone_must_be_positive() -> void:
	var cluster := PassiveTreeFixture.build_fire()
	cluster.keystone_power_dps_factor = 0.0
	cluster.keystone_power_ehp_factor = -1.0

	var problems := cluster.validate()

	assert_eq(problems.size(), 2)
	assert_true(problems[0].begins_with("keystone_power_dps_factor"), problems[0])
	assert_true(problems[1].begins_with("keystone_power_ehp_factor"), problems[1])


# Fehler (Daniel, 21.11.2026): Bei einer geraden Zahl Ringknoten liegt der Ringknoten gegenüber dem
# Eingang genau auf der Linie vom großen Knoten zum Schlüsselknoten. Der Schlüsselknoten hing
# trotzdem am großen Knoten und ließ sich ohne sichtbare Verbindung vergeben; jetzt hängt er an
# diesem Ringknoten, so wie das Bild es zeigt.
func test_with_an_even_ring_the_keystone_hangs_on_the_ring_node_in_its_line() -> void:
	var config := PassiveTreeFixture.build_config()
	config.clusters[0].ring_node_count = 4

	var tree := PassiveTree.build(config)

	assert_true(tree.are_linked("fire:ring:2", "fire:keystone"))
	assert_false(tree.are_linked("fire:notable", "fire:keystone"))
	assert_almost_eq(
		tree.find_node("fire:ring:2").position,
		Vector2(350.0, 0.0),
		Vector2.ONE * 0.01,
		"zwischen großem Knoten (300) und Schlüsselknoten (400)"
	)


func test_soul_fire_needs_the_outer_ring_node_not_only_soul_hunger() -> void:
	var tree := PassiveTree.build(_load_real_config())
	var allocated := PackedStringArray(["seele:ring:0", "seele:notable"])
	for index in 5:
		allocated.append("seele:path:%d" % index)

	assert_false(
		PassiveAllocation.is_reachable(tree, "seele:keystone", allocated), "nur Seelenhunger"
	)
	allocated.append("seele:ring:3")
	assert_true(PassiveAllocation.is_reachable(tree, "seele:keystone", allocated))


func _load_real_config() -> PassiveTreeConfig:
	return load("res://src/config/meta/passive_tree.tres") as PassiveTreeConfig
