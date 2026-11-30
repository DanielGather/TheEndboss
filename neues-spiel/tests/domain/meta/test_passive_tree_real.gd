extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 7.2, Etappe 6): die Tests des Generators am echten Baum. Der
# Graph hängt zusammen, jeder Knoten ist vom Start erreichbar, keine zwei Knoten überlappen, alle
# IDs sind eindeutig, zweimal bauen ergibt dasselbe, die Knotenzahl liegt zwischen 220 und 260.

const REAL_PATH: String = "res://src/config/meta/passive_tree.tres"
const UI_PATH: String = "res://src/config/meta/passive_tree_ui_config.tres"


func _load_real_config() -> PassiveTreeConfig:
	return load(REAL_PATH) as PassiveTreeConfig


## Die Zahl der Punkte vom Start zu jedem erreichbaren Knoten (Breitensuche).
func _distances(tree: PassiveTree) -> Dictionary[String, int]:
	var distances: Dictionary[String, int] = {PassiveTree.START_ID: 0}
	var queue: Array[String] = [PassiveTree.START_ID]
	while not queue.is_empty():
		var current: String = queue.pop_front()
		for neighbor_id in tree.find_node(current).neighbor_ids:
			if not distances.has(neighbor_id):
				distances[neighbor_id] = distances[current] + 1
				queue.append(neighbor_id)
	return distances


func _count_kind(tree: PassiveTree, kind: PassiveNode.Kind) -> int:
	var count := 0
	for node in tree.get_nodes():
		if node.kind == kind:
			count += 1
	return count


func test_the_real_tree_has_three_rings_24_clusters_10_keystones_and_4_sockets() -> void:
	var config := _load_real_config()
	var tree := PassiveTree.build(config)

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.ring_radius.size(), 3)
	assert_eq(config.get_ring_clusters(1).size(), 6)
	assert_eq(config.get_ring_clusters(2).size(), 8)
	assert_eq(config.get_ring_clusters(3).size(), 10)
	assert_eq(_count_kind(tree, PassiveNode.Kind.NOTABLE), 24)
	assert_eq(_count_kind(tree, PassiveNode.Kind.KEYSTONE), 10)
	assert_eq(_count_kind(tree, PassiveNode.Kind.SOCKET), 4)
	assert_eq(_count_kind(tree, PassiveNode.Kind.START), 1)


func test_the_real_tree_has_between_220_and_260_nodes() -> void:
	var node_count := PassiveTree.build(_load_real_config()).get_nodes().size()

	assert_between(node_count, 220, 260)


func test_every_node_of_the_real_tree_is_reachable_from_the_start() -> void:
	var tree := PassiveTree.build(_load_real_config())

	var distances := _distances(tree)

	assert_eq(distances.size(), tree.get_nodes().size())


func test_all_ids_of_the_real_tree_are_unique_and_links_are_mutual() -> void:
	var tree := PassiveTree.build(_load_real_config())
	var seen: Dictionary[String, bool] = {}
	for node in tree.get_nodes():
		assert_false(seen.has(node.id), node.id)
		seen[node.id] = true
		for neighbor_id in node.neighbor_ids:
			assert_true(tree.are_linked(neighbor_id, node.id), "%s - %s" % [node.id, neighbor_id])


func test_no_two_nodes_of_the_real_tree_overlap() -> void:
	# Abstand größer als die Summe der Radien, mit denen die Ansicht sie zeichnet.
	var ui := load(UI_PATH) as PassiveTreeUiConfig
	var nodes := PassiveTree.build(_load_real_config()).get_nodes()
	var overlaps: Array[String] = []
	for first_index in nodes.size():
		for second_index in range(first_index + 1, nodes.size()):
			var first := nodes[first_index]
			var second := nodes[second_index]
			var needed := ui.get_node_radius(first.kind) + ui.get_node_radius(second.kind)
			if first.position.distance_to(second.position) <= needed:
				overlaps.append("%s / %s" % [first.id, second.id])

	assert_eq(overlaps, [] as Array[String])


func test_building_twice_gives_the_same_tree() -> void:
	var first := PassiveTree.build(_load_real_config())
	var second := PassiveTree.build(_load_real_config())

	var first_nodes := first.get_nodes()
	var second_nodes := second.get_nodes()
	assert_eq(first_nodes.size(), second_nodes.size())
	for index in first_nodes.size():
		assert_eq(first_nodes[index].id, second_nodes[index].id)
		assert_eq(first_nodes[index].position, second_nodes[index].position)
		assert_eq(first_nodes[index].neighbor_ids, second_nodes[index].neighbor_ids)


func test_the_ids_in_save_files_stay_as_they_are() -> void:
	# Diese IDs stehen in Spielständen; die Reihenfolge der beiden Cluster in einer Weg-ID ist fest
	# (im Ring: der mit dem kleineren Winkel zuerst; nach außen: der innere zuerst).
	var tree := PassiveTree.build(_load_real_config())

	for node_id: String in [
		"start",
		"glut:small:0",
		"glut:small:5",
		"glut:notable",
		"wucht:small:4",
		"way:start:glut:0",
		"way:start:glut:2",
		"way:glut:wucht:0",
		"way:wucht:inferno:0",
		"way:flaechenglut:wucht:0",
		"way:inferno:glaskanone:0",
		"keystone:glaskanone",
		"keystone:seelenfeuer",
		"socket:wucht_geschosse",
		"socket:fokus_sammler",
		"socket:ausdauer_panzer",
		"socket:panzer_blutrausch",
	]:
		assert_not_null(tree.find_node(node_id), node_id)


func test_a_keystone_is_about_eighteen_to_twenty_points_from_the_start() -> void:
	var tree := PassiveTree.build(_load_real_config())
	var distances := _distances(tree)

	for node in tree.get_nodes():
		if node.kind == PassiveNode.Kind.KEYSTONE:
			assert_between(distances[node.id], 17, 20, node.id)


func test_every_socket_lies_between_two_neighbours_of_the_middle_ring() -> void:
	var config := _load_real_config()
	var tree := PassiveTree.build(config)

	for socket in config.sockets:
		var first := config.find_cluster(socket.between_cluster_ids[0])
		var second := config.find_cluster(socket.between_cluster_ids[1])
		assert_eq([first.ring, second.ring], [2, 2], String(socket.id))
		assert_true(config.are_ring_neighbors(first.id, second.id), String(socket.id))
		var clusters_reached: Dictionary[StringName, bool] = {}
		for neighbor_id in tree.find_node("socket:%s" % socket.id).neighbor_ids:
			clusters_reached[tree.find_node(neighbor_id).cluster_id] = true
		assert_true(clusters_reached.has(first.id), "%s hängt an %s" % [socket.id, first.id])


func test_the_way_nodes_give_the_bonus_of_their_sector() -> void:
	# PRD 7.3: Zerstörung (270°) +0,01 Angriffsschaden, Beständigkeit (150°) +0,25 Leben,
	# Gewandtheit (30°) +0,33 Tempo.
	var tree := PassiveTree.build(_load_real_config())

	assert_almost_eq(tree.find_node("way:start:glut:0").stats.attack_damage, 0.01, 0.0001)
	assert_almost_eq(tree.find_node("way:start:leben:0").stats.max_hp, 0.25, 0.0001)
	assert_almost_eq(tree.find_node("way:start:tempo:0").stats.move_speed, 0.33, 0.0001)
	for node in tree.get_nodes():
		if node.kind == PassiveNode.Kind.WAY:
			var gave := node.stats.attack_damage + node.stats.max_hp + node.stats.move_speed
			assert_gt(gave, 0.0, node.id)
