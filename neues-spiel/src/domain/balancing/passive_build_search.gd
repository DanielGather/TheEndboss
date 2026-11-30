class_name PassiveBuildSearch
extends RefCounted
## Sucht die stärkste Belegung des Passivbaums für eine Punktzahl (PRD Stäbe/Runen/Passivbaum 9.3):
## Die Budget-Figur soll die stärkste Belegung tragen, die der Baum hergibt, nicht eine von Hand
## gewählte. Gierig: Von den vergebenen Knoten aus nimmt die Suche den Weg mit dem größten Zuwachs
## je Punkt (Wege bis `max_step_cost` Punkte, damit sich auch ein großer Knoten hinter schwachen
## lohnt). Weil ein Schlüsselknoten weit außen liegt und der Weg dorthin Schritt für Schritt selten
## der beste ist, startet sie von keinem, von jedem und von jedem Paar von Schlüsselknoten aus und
## nimmt das beste Ergebnis. Reine Funktionen (Regel 5); `evaluate` bewertet eine Belegung
## (`PackedStringArray` -> `float`, größer ist stärker).


## Die stärkste gefundene Belegung mit höchstens `point_count` Knoten.
static func find_best(
	tree: PassiveTree, point_count: int, evaluate: Callable, max_step_cost: int
) -> PackedStringArray:
	var best := grow(tree, PackedStringArray(), point_count, evaluate, max_step_cost)
	var best_score: float = evaluate.call(best)
	for start in _collect_keystone_starts(tree, point_count):
		var build := grow(tree, start, point_count, evaluate, max_step_cost)
		var score: float = evaluate.call(build)
		if score > best_score:
			best = build
			best_score = score
	return best


## Wächst von `start` aus gierig, bis die Punkte verbraucht sind oder nichts mehr erreichbar ist.
static func grow(
	tree: PassiveTree,
	start: PackedStringArray,
	point_count: int,
	evaluate: Callable,
	max_step_cost: int
) -> PackedStringArray:
	var allocated := start.duplicate()
	while allocated.size() < point_count:
		var remaining := point_count - allocated.size()
		var base_score: float = evaluate.call(allocated)
		var best_path := PackedStringArray()
		var best_gain := -INF
		for path in _collect_paths(tree, allocated, mini(remaining, max_step_cost)):
			var candidate := allocated.duplicate()
			candidate.append_array(path)
			var gain_per_point: float = (evaluate.call(candidate) - base_score) / path.size()
			if gain_per_point > best_gain:
				best_gain = gain_per_point
				best_path = path
		if best_path.is_empty():
			break
		allocated.append_array(best_path)
	return allocated


## Die Wege zu allen noch nicht vergebenen Knoten, die höchstens `max_cost` Punkte kosten (eine
## Breitensuche von den vergebenen Knoten aus), in der Reihenfolge des Baums.
static func _collect_paths(
	tree: PassiveTree, allocated: PackedStringArray, max_cost: int
) -> Array[PackedStringArray]:
	var came_from: Dictionary[String, String] = {PassiveTree.START_ID: ""}
	var cost: Dictionary[String, int] = {PassiveTree.START_ID: 0}
	var queue: Array[String] = [PassiveTree.START_ID]
	for node_id in allocated:
		came_from[node_id] = ""
		cost[node_id] = 0
		queue.append(node_id)
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		if cost[current] >= max_cost:
			continue
		for neighbor_id in tree.find_node(current).neighbor_ids:
			if cost.has(neighbor_id):
				continue
			cost[neighbor_id] = cost[current] + 1
			came_from[neighbor_id] = current
			queue.append(neighbor_id)
	var paths: Array[PackedStringArray] = []
	for node in tree.get_nodes():
		if cost.get(node.id, 0) == 0:
			continue
		var path := PackedStringArray()
		var step := node.id
		while cost[step] > 0:
			path.append(step)
			step = came_from[step]
		path.reverse()
		paths.append(path)
	return paths


## Die Starts der Suche: der Weg zu jedem Schlüsselknoten und zu jedem Paar, soweit er in die
## Punktzahl passt.
static func _collect_keystone_starts(
	tree: PassiveTree, point_count: int
) -> Array[PackedStringArray]:
	var keystone_ids: Array[String] = []
	for node in tree.get_nodes():
		if node.kind == PassiveNode.Kind.KEYSTONE:
			keystone_ids.append(node.id)
	var starts: Array[PackedStringArray] = []
	for first_index in keystone_ids.size():
		var to_first := tree.path_to(PackedStringArray(), keystone_ids[first_index])
		if to_first.is_empty() or to_first.size() > point_count:
			continue
		starts.append(to_first)
		for second_index in range(first_index + 1, keystone_ids.size()):
			var to_both := to_first.duplicate()
			to_both.append_array(tree.path_to(to_first, keystone_ids[second_index]))
			if to_both.size() <= point_count:
				starts.append(to_both)
	return starts
