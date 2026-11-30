extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 7.2, Etappe 6): der Passivbaum als Graph aus der Config, nach dem
# Generator aus CFBTS. Start in der Mitte, Cluster auf Ringen (Kreis kleiner Knoten um den großen
# Knoten), Wege aus Wegknoten, Schlüsselknoten am Außenrand, Fassungen. Hier die kleine
# Test-Config (`PassiveTreeFixture`, Lage von Hand nachgerechnet); der echte Baum steht in
# `test_passive_tree_real.gd`.

var _tree: PassiveTree


func before_each() -> void:
	_tree = PassiveTreeFixture.build_tree()


func test_every_node_of_the_two_clusters_is_built() -> void:
	# Start + fire (4 klein, groß) + life (3 klein, groß) + Schlüsselknoten + je 2 Wegknoten vom
	# Start + Fassung und 2 Wegknoten zwischen den Clustern (Weg 360,6 lang, Abstand 100).
	assert_eq(_tree.get_nodes().size(), 1 + 5 + 4 + 1 + 4 + 3)
	assert_eq(_tree.find_node("start").kind, PassiveNode.Kind.START)
	assert_eq(_tree.find_node("fire:small:0").kind, PassiveNode.Kind.SMALL)
	assert_eq(_tree.find_node("fire:notable").kind, PassiveNode.Kind.NOTABLE)
	assert_eq(_tree.find_node("keystone:doppelfeuer").kind, PassiveNode.Kind.KEYSTONE)
	assert_eq(_tree.find_node("way:start:fire:0").kind, PassiveNode.Kind.WAY)
	assert_eq(_tree.find_node("socket:s1").kind, PassiveNode.Kind.SOCKET)


func test_the_layout_puts_the_cluster_on_its_ring_and_small_node_zero_towards_the_start() -> void:
	var tolerance := Vector2.ONE * 0.01
	assert_eq(_tree.find_node("start").position, Vector2.ZERO)
	assert_almost_eq(_tree.find_node("fire:notable").position, Vector2(300.0, 0.0), tolerance)
	assert_almost_eq(_tree.find_node("fire:small:0").position, Vector2(250.0, 0.0), tolerance)
	assert_almost_eq(_tree.find_node("fire:small:1").position, Vector2(300.0, -50.0), tolerance)
	assert_almost_eq(_tree.find_node("fire:small:2").position, Vector2(350.0, 0.0), tolerance)
	assert_almost_eq(_tree.find_node("life:notable").position, Vector2(0.0, 300.0), tolerance)
	assert_almost_eq(_tree.find_node("life:small:0").position, Vector2(0.0, 250.0), tolerance)
	assert_almost_eq(
		_tree.find_node("keystone:doppelfeuer").position, Vector2(440.0, 0.0), tolerance
	)


func test_the_small_nodes_form_a_closed_circle() -> void:
	for index in 4:
		assert_true(_tree.are_linked("fire:small:%d" % index, "fire:small:%d" % ((index + 1) % 4)))
	assert_false(_tree.are_linked("fire:small:0", "fire:small:2"))


func test_the_notable_hangs_on_the_small_node_opposite_the_start() -> void:
	# Gerade Zahl: einer gegenüber. Ungerade Zahl: die beiden gegenüber.
	assert_eq(_tree.find_node("fire:notable").neighbor_ids, PackedStringArray(["fire:small:2"]))
	assert_eq(
		_tree.find_node("life:notable").neighbor_ids,
		PackedStringArray(["life:small:1", "life:small:2"])
	)


func test_a_way_of_way_nodes_leads_from_the_start_to_the_nearest_small_node() -> void:
	# 250 lang, Abstand 100: zwei Wegknoten, gleichmäßig verteilt.
	assert_true(_tree.are_linked("start", "way:start:fire:0"))
	assert_true(_tree.are_linked("way:start:fire:0", "way:start:fire:1"))
	assert_true(_tree.are_linked("way:start:fire:1", "fire:small:0"))
	assert_false(_tree.are_linked("start", "fire:small:0"))
	assert_almost_eq(
		_tree.find_node("way:start:fire:0").position, Vector2(250.0 / 3.0, 0.0), Vector2.ONE * 0.01
	)


func test_a_way_node_gives_the_bonus_of_the_nearest_zone() -> void:
	assert_eq(_tree.find_node("way:start:fire:0").stats.attack_damage, 0.05)
	assert_eq(_tree.find_node("way:start:fire:0").display_name, "Angriffsschaden")
	assert_eq(_tree.find_node("way:start:fire:0").zone, PassiveZone.Zone.DESTRUCTION)
	assert_eq(_tree.find_node("way:start:life:1").stats.max_hp, 1.0)
	# Zwischen den Clustern: (62,5, 187,5) liegt bei 72°, näher an der Beständigkeit (90°).
	assert_eq(_tree.find_node("way:fire:life:2").stats.max_hp, 1.0)
	assert_eq(_tree.find_node("way:fire:life:2").zone, PassiveZone.Zone.RESILIENCE)


func test_the_socket_replaces_the_first_way_node_between_its_clusters() -> void:
	# Die nächsten kleinen Knoten sind fire:small:0 (250, 0) und life:small:0 (0, 250): 353,6 lang,
	# also drei Knoten bei einem Viertel, der Hälfte und drei Vierteln.
	assert_null(_tree.find_node("way:fire:life:0"))
	assert_true(_tree.are_linked("fire:small:0", "socket:s1"))
	assert_true(_tree.are_linked("socket:s1", "way:fire:life:1"))
	assert_true(_tree.are_linked("way:fire:life:2", "life:small:0"))
	var socket := _tree.find_node("socket:s1")
	assert_almost_eq(socket.position, Vector2(187.5, 62.5), Vector2.ONE * 0.01)
	assert_eq(socket.display_name, "Fassung")
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(socket.stats.get_value(stat_key), 0.0, "eine Fassung gibt selbst nichts")


func test_a_socket_forces_a_way_node_even_on_a_short_way() -> void:
	var config := PassiveTreeFixture.build_config()
	config.path_spacing = 1000.0

	var tree := PassiveTree.build(config)

	assert_true(tree.are_linked("fire:small:0", "socket:s1"))
	assert_true(tree.are_linked("socket:s1", "life:small:0"))


func test_the_keystone_hangs_on_the_nearest_small_node_of_its_cluster() -> void:
	# 90 entfernt, Abstand 100: kein Wegknoten dazwischen.
	var keystone := _tree.find_node("keystone:doppelfeuer")

	assert_eq(keystone.neighbor_ids, PackedStringArray(["fire:small:2"]))
	assert_eq(keystone.description, "Ein Geschoss mehr.")
	assert_eq(keystone.cluster_id, &"fire")
	assert_eq(keystone.effects.size(), 1)


func test_two_clusters_have_one_way_between_them_not_two() -> void:
	assert_null(_tree.find_node("way:life:fire:0"))
	assert_null(_tree.find_node("way:life:fire:1"))


func test_small_nodes_get_the_variants_in_turn() -> void:
	var config := PassiveTreeFixture.build_config()
	config.clusters[0].small_variants.append(
		PassiveTreeFixture.build_bonus({Stats.StatKey.MOVE_SPEED: 2.0})
	)

	var tree := PassiveTree.build(config)

	assert_eq(tree.find_node("fire:small:0").stats.attack_damage, 0.1)
	assert_eq(tree.find_node("fire:small:1").stats.move_speed, 2.0)
	assert_eq(tree.find_node("fire:small:1").display_name, "Bewegungstempo")
	assert_eq(tree.find_node("fire:small:2").stats.attack_damage, 0.1)


func test_a_node_carries_the_power_factors_of_its_bonus() -> void:
	var config := PassiveTreeFixture.build_config()
	config.keystones[0].bonus.power_dps_factor = 1.2
	config.keystones[0].bonus.power_ehp_factor = 1.1

	var tree := PassiveTree.build(config)

	assert_eq(tree.find_node("keystone:doppelfeuer").power_dps_factor, 1.2)
	assert_eq(tree.find_node("keystone:doppelfeuer").power_ehp_factor, 1.1)
	assert_eq(tree.find_node("fire:notable").power_dps_factor, 1.0)
	assert_eq(tree.find_node("fire:small:0").power_ehp_factor, 1.0)


func test_path_to_lists_the_nodes_to_allocate_in_order() -> void:
	var none := PackedStringArray()

	assert_eq(
		_tree.path_to(none, "fire:notable"),
		PackedStringArray(
			[
				"way:start:fire:0",
				"way:start:fire:1",
				"fire:small:0",
				"fire:small:1",
				"fire:small:2",
				"fire:notable"
			]
		)
	)
	assert_eq(
		_tree.path_to(PackedStringArray(["way:start:fire:0", "way:start:fire:1"]), "fire:small:0"),
		PackedStringArray(["fire:small:0"])
	)


func test_path_to_is_empty_for_allocated_unknown_nodes_and_the_start() -> void:
	var allocated := PackedStringArray(["way:start:fire:0"])

	assert_eq(_tree.path_to(allocated, "way:start:fire:0"), PackedStringArray())
	assert_eq(_tree.path_to(allocated, "nope"), PackedStringArray())
	assert_eq(_tree.path_to(allocated, "start"), PackedStringArray())


func test_every_link_is_listed_once() -> void:
	var seen: Dictionary[String, bool] = {}
	for link in _tree.get_links():
		var key := "%s|%s" % [link[0], link[1]]
		assert_false(seen.has(key))
		seen[key] = true


func test_the_fixture_config_is_valid() -> void:
	assert_eq(PassiveTreeFixture.build_config().validate(), [] as Array[String])
