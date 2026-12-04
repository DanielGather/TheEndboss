class_name PassiveTree
extends RefCounted
## Der Passivbaum als Graph (PRD Stäbe/Runen/Passivbaum 7.2, nach `core/passive_tree.gd` aus
## CFBTS), gebaut aus der `PassiveTreeConfig`: der Start in der Mitte, Cluster auf Ringen darum
## (ein Kreis kleiner Knoten um einen großen Knoten), Wege aus Wegknoten zwischen den Clustern,
## Schlüsselknoten am Außenrand und Fassungen. Verbunden wird jeder Cluster mit seinen beiden
## Nachbarn im Ring und mit dem nächsten Cluster des Rings weiter innen, der innere Ring mit dem
## Start. Reine Rechnung (Regel 5), nach `build` nie verändert.

const START_ID: String = "start"
## Zwei Abstände gelten als gleich, wenn sie sich um weniger unterscheiden (so entscheidet bei
## Gleichstand die Reihenfolge und nicht ein Rundungsfehler).
const DISTANCE_TOLERANCE: float = 0.01

var _nodes: Dictionary[String, PassiveNode] = {}
## Die Knoten, an denen eine Gruppe (Start, Cluster, Schlüsselknoten) einen Weg annimmt.
var _members: Dictionary[String, PackedStringArray] = {}


static func build(config: PassiveTreeConfig) -> PassiveTree:
	var tree := PassiveTree.new()
	var start := PassiveNode.create(
		START_ID, PassiveNode.Kind.START, config.start_name, Vector2.ZERO, null
	)
	start.description = config.start_description
	tree._add(start)
	tree._members[START_ID] = PackedStringArray([START_ID])
	for cluster in config.clusters:
		tree._build_cluster(cluster, config)
	var socket_by_pair: Dictionary[String, PassiveSocketDef] = {}
	for socket in config.sockets:
		var pair := socket.between_cluster_ids
		socket_by_pair["%s|%s" % [pair[0], pair[1]]] = socket
		socket_by_pair["%s|%s" % [pair[1], pair[0]]] = socket
	for link in _collect_ring_links(config):
		var socket: PassiveSocketDef = socket_by_pair.get("%s|%s" % [link[0], link[1]], null)
		tree._connect(link[0], link[1], config, config.path_spacing, socket)
	var outward_links := _collect_outward_links(config)
	for keystone in config.keystones:
		tree._build_keystone(keystone, config)
		outward_links.append(PackedStringArray([keystone.attach_cluster_id, keystone.id]))
	for link in outward_links:
		tree._connect(link[0], link[1], config, config.radial_path_spacing, null)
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


## Die Knoten, die zu vergeben sind, um `target_id` von den vergebenen Knoten (oder vom Start) aus
## zu erreichen: der kürzeste Weg in der Reihenfolge des Vergebens, der Zielknoten zuletzt. Leer,
## wenn das Ziel schon vergeben, der Start oder unbekannt ist. Bei gleich langen Wegen entscheidet
## die Reihenfolge der Nachbarn (immer dieselbe).
func path_to(allocated_ids: PackedStringArray, target_id: String) -> PackedStringArray:
	var path := PackedStringArray()
	if target_id == START_ID or allocated_ids.has(target_id) or not _nodes.has(target_id):
		return path
	var came_from: Dictionary[String, String] = {target_id: ""}
	var queue: Array[String] = [target_id]
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		for neighbor_id in _nodes[current].neighbor_ids:
			if came_from.has(neighbor_id):
				continue
			came_from[neighbor_id] = current
			if neighbor_id == START_ID or allocated_ids.has(neighbor_id):
				var step := current
				while not step.is_empty():
					path.append(step)
					step = came_from[step]
				return path
			queue.append(neighbor_id)
	return path


## Die Wege innerhalb der Ringe, als Paare von Cluster-Kennungen in fester Reihenfolge (sie
## bestimmt die IDs der Wegknoten): je Ring jeder Cluster mit dem nächsten nach Winkel.
static func _collect_ring_links(config: PassiveTreeConfig) -> Array[PackedStringArray]:
	var links: Array[PackedStringArray] = []
	for ring in range(1, config.ring_radius.size() + 1):
		var ring_clusters := config.get_ring_clusters(ring)
		# Zwei Cluster haben nur eine Verbindung, nicht eine in jede Richtung.
		var link_count := (
			ring_clusters.size() if ring_clusters.size() > 2 else ring_clusters.size() - 1
		)
		for index in link_count:
			var next := ring_clusters[(index + 1) % ring_clusters.size()]
			links.append(PackedStringArray([ring_clusters[index].id, next.id]))
	return links


## Die Wege nach außen: jeder Cluster mit dem nächstgelegenen des Rings weiter innen (bei gleichem
## Winkelabstand der mit dem kleineren Winkel), dann der Start mit jedem Cluster des inneren Rings.
static func _collect_outward_links(config: PassiveTreeConfig) -> Array[PackedStringArray]:
	var links: Array[PackedStringArray] = []
	for ring in range(2, config.ring_radius.size() + 1):
		var inner_clusters := config.get_ring_clusters(ring - 1)
		for cluster in config.get_ring_clusters(ring):
			var nearest: PassiveClusterDef = null
			var nearest_gap := INF
			for inner in inner_clusters:
				var gap := PassiveZone.angle_gap_deg(inner.angle_deg, cluster.angle_deg)
				if gap < nearest_gap - DISTANCE_TOLERANCE:
					nearest = inner
					nearest_gap = gap
			if nearest != null:
				links.append(PackedStringArray([nearest.id, cluster.id]))
	for cluster in config.get_ring_clusters(1):
		links.append(PackedStringArray([START_ID, cluster.id]))
	return links


## Ein Kreis kleiner Knoten um den großen Knoten. Der kleine Knoten 0 zeigt zur Mitte des Baums; die
## kleinen Knoten sind im Kreis verbunden, der große hängt an dem (bei ungerader Zahl: den beiden)
## gegenüber der Mitte.
func _build_cluster(cluster: PassiveClusterDef, config: PassiveTreeConfig) -> void:
	var prefix := String(cluster.id)
	var center := _polar(config.ring_radius[cluster.ring - 1], cluster.angle_deg)
	var inward_deg := cluster.angle_deg + 180.0
	var count := cluster.small_node_count
	var small_ids := PackedStringArray()
	for index in count:
		var small := PassiveNode.create(
			"%s:small:%d" % [prefix, index],
			PassiveNode.Kind.SMALL,
			cluster.notable_name,
			center + _polar(config.cluster_radius, inward_deg + 360.0 * index / count),
			null
		)
		small.apply_bonus(cluster.small_variants[index % cluster.small_variants.size()])
		small.cluster_id = cluster.id
		small.zone = cluster.zone
		_add(small)
		small_ids.append(small.id)
	for index in count:
		_link(small_ids[index], small_ids[(index + 1) % count])

	var notable := PassiveNode.create(
		"%s:notable" % prefix, PassiveNode.Kind.NOTABLE, cluster.notable_name, center, null
	)
	notable.apply_bonus(cluster.notable)
	notable.display_name = cluster.notable_name
	notable.cluster_id = cluster.id
	notable.zone = cluster.zone
	notable.color = cluster.color
	_add(notable)
	var opposite := int(count / 2.0)
	_link(notable.id, small_ids[opposite])
	if count % 2 == 1:
		_link(notable.id, small_ids[opposite + 1])
	_members[prefix] = small_ids


func _build_keystone(keystone: PassiveKeystoneDef, config: PassiveTreeConfig) -> void:
	var cluster := config.find_cluster(keystone.attach_cluster_id)
	var node := PassiveNode.create(
		"keystone:%s" % keystone.id,
		PassiveNode.Kind.KEYSTONE,
		keystone.display_name,
		_polar(config.keystone_radius, cluster.angle_deg),
		null
	)
	node.apply_bonus(keystone.bonus)
	node.display_name = keystone.display_name
	node.description = keystone.description
	node.glyph = keystone.glyph
	node.cluster_id = cluster.id
	node.zone = cluster.zone
	node.color = cluster.color
	_add(node)
	_members[String(keystone.id)] = PackedStringArray([node.id])


## Verbindet zwei Gruppen an ihren beiden nächstgelegenen Knoten durch einen Weg aus Wegknoten im
## Abstand `spacing`. Eine Fassung ersetzt den ersten Wegknoten (und erzwingt einen); die große
## Fassung trägt ihren eigenen Namen und Text.
func _connect(
	first_group: String,
	second_group: String,
	config: PassiveTreeConfig,
	spacing: float,
	socket: PassiveSocketDef
) -> void:
	var from_id := ""
	var to_id := ""
	var best_gap := INF
	for first_id in _members[first_group]:
		for second_id in _members[second_group]:
			var gap := _nodes[first_id].position.distance_to(_nodes[second_id].position)
			if gap < best_gap - DISTANCE_TOLERANCE:
				best_gap = gap
				from_id = first_id
				to_id = second_id
	var has_socket := socket != null
	var count := int(best_gap / spacing)
	if has_socket:
		count = maxi(count, 1)
	var from := _nodes[from_id].position
	var to := _nodes[to_id].position
	var previous_id := from_id
	for index in count:
		var way_position := from.lerp(to, float(index + 1) / (count + 1))
		var zone_def := config.find_way_zone(rad_to_deg(way_position.angle()))
		var way: PassiveNode
		if index == 0 and has_socket:
			way = PassiveNode.create(
				"socket:%s" % socket.id,
				PassiveNode.Kind.SOCKET,
				config.large_socket_name if socket.accepts_large else config.socket_name,
				way_position,
				null
			)
			way.description = (
				config.large_socket_description
				if socket.accepts_large
				else config.socket_description
			)
		else:
			way = PassiveNode.create(
				"way:%s:%s:%d" % [first_group, second_group, index],
				PassiveNode.Kind.WAY,
				config.start_name,
				way_position,
				null
			)
			if zone_def != null:
				way.apply_bonus(zone_def.way_bonus)
		if zone_def != null:
			way.zone = zone_def.zone
			way.color = zone_def.color
		_add(way)
		_link(previous_id, way.id)
		previous_id = way.id
	_link(previous_id, to_id)


static func _polar(distance: float, angle_deg: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(angle_deg)) * distance


func _add(node: PassiveNode) -> void:
	_nodes[node.id] = node


func _link(first_id: String, second_id: String) -> void:
	if first_id == second_id or are_linked(first_id, second_id):
		return
	_nodes[first_id].neighbor_ids.append(second_id)
	_nodes[second_id].neighbor_ids.append(first_id)
