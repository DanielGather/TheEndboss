class_name PassiveTree
extends RefCounted
## Der Passivbaum als Graph (Wunsch von Daniel vom 15.11.2026), gebaut aus der `PassiveTreeConfig`:
## Start in der Mitte; je Gruppe ein Pfad kleiner Knoten vom Start zum Ring, ein Ring kleiner Knoten
## um den großen Knoten (jeder Ringknoten ist mit dem nächsten und mit dem großen Knoten verbunden)
## und optional ein Schlüsselknoten hinter dem großen (an ihm oder, liegt ein Ringknoten auf der
## Linie dorthin, an diesem). Benachbarte Gruppen (in der Reihenfolge der Config, die letzte mit der
## ersten) verbinden die beiden nächsten Ringknoten, wenn sie nah genug beieinander liegen. Reine
## Rechnung (Regel 5), nach `build` nie verändert.

const START_ID: String = "start"

var _nodes: Dictionary[String, PassiveNode] = {}


static func build(config: PassiveTreeConfig) -> PassiveTree:
	var tree := PassiveTree.new()
	var start := PassiveNode.create(
		START_ID, PassiveNode.Kind.START, config.start_name, Vector2.ZERO, null
	)
	start.description = config.start_description
	tree._add(start)
	var rings: Array[PackedStringArray] = []
	for cluster in config.clusters:
		rings.append(tree._build_cluster(cluster, config))
	if rings.size() > 1:
		for index in rings.size():
			tree._link_nearest(
				rings[index], rings[(index + 1) % rings.size()], config.cross_link_max_distance
			)
	return tree


## Der Knoten mit dieser ID oder `null`.
func find_node(node_id: String) -> PassiveNode:
	return _nodes.get(node_id, null)


## Alle Knoten (der Start zuerst).
func get_nodes() -> Array[PassiveNode]:
	var nodes: Array[PassiveNode] = []
	nodes.assign(_nodes.values())
	return nodes


## Jede Verbindung einmal, als Paar von IDs.
func get_links() -> Array[PackedStringArray]:
	var links: Array[PackedStringArray] = []
	for node in get_nodes():
		for neighbor_id in node.neighbor_ids:
			if node.id < neighbor_id:
				links.append(PackedStringArray([node.id, neighbor_id]))
	return links


func are_linked(first_id: String, second_id: String) -> bool:
	var node := find_node(first_id)
	return node != null and node.neighbor_ids.has(second_id)


## Baut eine Gruppe und gibt die IDs ihres Rings zurück.
func _build_cluster(cluster: PassiveClusterDef, config: PassiveTreeConfig) -> PackedStringArray:
	var prefix := String(cluster.id)
	var direction := Vector2.from_angle(deg_to_rad(cluster.angle_deg))
	var center := direction * cluster.distance
	var small_stats := StatBlock.with_values({cluster.small_stat: cluster.small_value})
	var small_name := Stats.get_definition(cluster.small_stat).label

	# Der Ring: Knoten 0 zeigt zum Start, die übrigen gleichmäßig herum.
	var ring_ids := PackedStringArray()
	var toward_start := (-direction).angle()
	for index in cluster.ring_node_count:
		var angle := toward_start + TAU * index / cluster.ring_node_count
		var ring_node := PassiveNode.create(
			"%s:ring:%d" % [prefix, index],
			PassiveNode.Kind.SMALL,
			small_name,
			center + Vector2.from_angle(angle) * config.ring_radius,
			small_stats
		)
		ring_node.cluster_id = cluster.id
		_add(ring_node)
		ring_ids.append(ring_node.id)
	for index in ring_ids.size() - 1:
		_link(ring_ids[index], ring_ids[index + 1])

	var notable := PassiveNode.create(
		"%s:notable" % prefix,
		PassiveNode.Kind.NOTABLE,
		cluster.notable_name,
		center,
		cluster.notable_stats
	)
	notable.cluster_id = cluster.id
	notable.color = cluster.color
	_add(notable)
	for ring_id in ring_ids:
		_link(ring_id, notable.id)

	# Der Pfad vom Start zum Ringknoten 0, gleichmäßig verteilt.
	var entry := find_node(ring_ids[0]).position
	var previous_id := START_ID
	for index in cluster.path_node_count:
		var share := float(index + 1) / (cluster.path_node_count + 1)
		var path_node := PassiveNode.create(
			"%s:path:%d" % [prefix, index],
			PassiveNode.Kind.SMALL,
			small_name,
			Vector2.ZERO.lerp(entry, share),
			small_stats
		)
		path_node.cluster_id = cluster.id
		_add(path_node)
		_link(previous_id, path_node.id)
		previous_id = path_node.id
	_link(previous_id, ring_ids[0])

	if cluster.has_keystone():
		var keystone := PassiveNode.create(
			"%s:keystone" % prefix,
			PassiveNode.Kind.KEYSTONE,
			cluster.keystone_name,
			center + direction * config.keystone_distance,
			cluster.keystone_stats
		)
		keystone.description = cluster.keystone_description
		keystone.effects = cluster.keystone_effects
		keystone.power_dps_factor = cluster.keystone_power_dps_factor
		keystone.power_ehp_factor = cluster.keystone_power_ehp_factor
		if cluster.keystone_percent_stats != null:
			keystone.percent_stats = cluster.keystone_percent_stats
		keystone.cluster_id = cluster.id
		keystone.color = cluster.color
		_add(keystone)
		# Bei einer geraden Zahl Ringknoten liegt der gegenüber dem Eingang genau auf der Linie vom
		# großen Knoten zum Schlüsselknoten; der Schlüsselknoten hängt dann an ihm, so wie das Bild
		# es zeigt (Fehler, den Daniel am 21.11.2026 meldete). Sonst hängt er am großen Knoten.
		var anchor_id := notable.id
		if ring_ids.size() % 2 == 0:
			anchor_id = ring_ids[int(ring_ids.size() / 2.0)]
		_link(anchor_id, keystone.id)
	return ring_ids


## Verbindet die beiden nächsten Knoten zweier Ringe, wenn sie höchstens `max_distance` auseinander
## liegen.
func _link_nearest(
	first_ring: PackedStringArray, second_ring: PackedStringArray, max_distance: float
) -> void:
	var best_pair := PackedStringArray()
	var best_distance := INF
	for first_id in first_ring:
		for second_id in second_ring:
			var gap := find_node(first_id).position.distance_to(find_node(second_id).position)
			if gap < best_distance:
				best_distance = gap
				best_pair = PackedStringArray([first_id, second_id])
	if best_pair.size() == 2 and best_distance <= max_distance:
		_link(best_pair[0], best_pair[1])


func _add(node: PassiveNode) -> void:
	_nodes[node.id] = node


func _link(first_id: String, second_id: String) -> void:
	if first_id == second_id or are_linked(first_id, second_id):
		return
	_nodes[first_id].neighbor_ids.append(second_id)
	_nodes[second_id].neighbor_ids.append(first_id)
