class_name PassiveAllocation
extends RefCounted
## Die Regeln des Passivbaums (Wunsch von Daniel vom 15.11.2026): Der Start ist immer vergeben. Ein
## Knoten lässt sich vergeben, wenn ein Punkt frei ist und er an einen vergebenen grenzt; er lässt
## sich kostenlos zurücknehmen, solange alle übrigen mit dem Start verbunden bleiben. Die Boni der
## vergebenen Knoten addieren sich, ihre Effekte gelten für jede Fähigkeit mit passenden Tags. Reine
## Entscheidung (Regel 5): `plan_*` liefert die neue Liste oder einen Fehler mit Code.


## Freie Punkte: alle Punkte der Level-ups minus die vergebenen Knoten (nie unter 0).
static func get_available_points(level: CharacterLevel, allocated_ids: PackedStringArray) -> int:
	return maxi(level.total_points - allocated_ids.size(), 0)


## Ist dieser Knoten vergeben (der Start immer)?
static func is_allocated(node_id: String, allocated_ids: PackedStringArray) -> bool:
	return node_id == PassiveTree.START_ID or allocated_ids.has(node_id)


## Grenzt dieser (noch nicht vergebene) Knoten an einen vergebenen?
static func is_reachable(
	tree: PassiveTree, node_id: String, allocated_ids: PackedStringArray
) -> bool:
	var node := tree.find_node(node_id)
	if node == null:
		return false
	for neighbor_id in node.neighbor_ids:
		if is_allocated(neighbor_id, allocated_ids):
			return true
	return false


static func plan_allocate(
	tree: PassiveTree, allocated_ids: PackedStringArray, node_id: String, available_points: int
) -> Outcome:
	if tree.find_node(node_id) == null:
		return Outcome.failure(
			ErrorCodes.PASSIVE_UNKNOWN_NODE, 'Den Knoten "%s" gibt es nicht.' % node_id
		)
	if is_allocated(node_id, allocated_ids):
		return Outcome.failure(
			ErrorCodes.PASSIVE_NODE_ALREADY_ALLOCATED, "Dieser Knoten ist schon vergeben."
		)
	if not is_reachable(tree, node_id, allocated_ids):
		return Outcome.failure(
			ErrorCodes.PASSIVE_NODE_NOT_REACHABLE,
			"Dieser Knoten grenzt an keinen vergebenen Knoten."
		)
	if available_points <= 0:
		return Outcome.failure(ErrorCodes.PASSIVE_NO_POINTS, "Kein Punkt frei.")
	var updated := allocated_ids.duplicate()
	updated.append(node_id)
	return PassiveAllocationPlan.create(updated)


## Vergeben entlang des Wegs (PRD Stäbe/Runen/Passivbaum 7.6): der kürzeste Weg von den vergebenen
## Knoten zu `target_id`, ganz oder gar nicht. Erfolg ist ein `PassiveAllocationPlan`. Fehlschlag:
## PASSIVE_UNKNOWN_NODE, PASSIVE_NODE_ALREADY_ALLOCATED, PASSIVE_NODE_NOT_REACHABLE oder
## PASSIVE_NO_POINTS (die Meldung nennt, wie viele Punkte der Weg braucht).
static func plan_allocate_path(
	tree: PassiveTree, allocated_ids: PackedStringArray, target_id: String, available_points: int
) -> Outcome:
	if tree.find_node(target_id) == null:
		return Outcome.failure(
			ErrorCodes.PASSIVE_UNKNOWN_NODE, 'Den Knoten "%s" gibt es nicht.' % target_id
		)
	if is_allocated(target_id, allocated_ids):
		return Outcome.failure(
			ErrorCodes.PASSIVE_NODE_ALREADY_ALLOCATED, "Dieser Knoten ist schon vergeben."
		)
	var path := tree.path_to(allocated_ids, target_id)
	if path.is_empty():
		return Outcome.failure(
			ErrorCodes.PASSIVE_NODE_NOT_REACHABLE, "Zu diesem Knoten führt kein Weg."
		)
	if available_points <= 0:
		return Outcome.failure(ErrorCodes.PASSIVE_NO_POINTS, "Kein Punkt frei.")
	if path.size() > available_points:
		var message := CountText.pick(
			available_points,
			"Der Weg dorthin braucht %d Punkte, frei ist %d.",
			"Der Weg dorthin braucht %d Punkte, frei sind %d."
		)
		return Outcome.failure(
			ErrorCodes.PASSIVE_NO_POINTS, message % [path.size(), available_points]
		)
	var updated := allocated_ids.duplicate()
	updated.append_array(path)
	return PassiveAllocationPlan.create(updated)


static func plan_refund(
	tree: PassiveTree, allocated_ids: PackedStringArray, node_id: String
) -> Outcome:
	if node_id == PassiveTree.START_ID:
		return Outcome.failure(
			ErrorCodes.PASSIVE_NODE_IS_START, "Der Startknoten bleibt immer vergeben."
		)
	if not allocated_ids.has(node_id):
		return Outcome.failure(
			ErrorCodes.PASSIVE_NODE_NOT_ALLOCATED, "Dieser Knoten ist nicht vergeben."
		)
	var remaining := allocated_ids.duplicate()
	remaining.remove_at(remaining.find(node_id))
	if keep_connected(tree, remaining).size() != remaining.size():
		return Outcome.failure(
			ErrorCodes.PASSIVE_REFUND_DISCONNECTS,
			"Andere vergebene Knoten hängen an diesem; nimm erst die äußeren zurück."
		)
	return PassiveAllocationPlan.create(remaining)


## Nur die bekannten Knoten, die über vergebene Knoten mit dem Start verbunden sind, in der
## Reihenfolge der Eingabe (für Spielstände nach einer Änderung des Baums).
static func keep_connected(
	tree: PassiveTree, allocated_ids: PackedStringArray
) -> PackedStringArray:
	var connected: Dictionary[String, bool] = {PassiveTree.START_ID: true}
	var frontier: Array[String] = [PassiveTree.START_ID]
	while not frontier.is_empty():
		var node := tree.find_node(frontier.pop_back())
		for neighbor_id in node.neighbor_ids:
			if not connected.has(neighbor_id) and allocated_ids.has(neighbor_id):
				connected[neighbor_id] = true
				frontier.append(neighbor_id)
	var kept := PackedStringArray()
	for node_id in allocated_ids:
		if connected.has(node_id) and not kept.has(node_id):
			kept.append(node_id)
	return kept


## Die flachen Boni aller vergebenen Knoten zusammen.
static func compute_bonus(tree: PassiveTree, allocated_ids: PackedStringArray) -> StatBlock:
	return _sum_blocks(tree, allocated_ids, func(node: PassiveNode) -> StatBlock: return node.stats)


## Die Prozent-Boni aller vergebenen Knoten zusammen (-0,4 = 40 % weniger).
static func compute_percent_bonus(tree: PassiveTree, allocated_ids: PackedStringArray) -> StatBlock:
	return _sum_blocks(
		tree, allocated_ids, func(node: PassiveNode) -> StatBlock: return node.percent_stats
	)


## Die vergebenen Knoten (unbekannte IDs fehlen), z. B. für die Spielerstärke.
static func find_nodes(tree: PassiveTree, allocated_ids: PackedStringArray) -> Array[PassiveNode]:
	var nodes: Array[PassiveNode] = []
	for node_id in allocated_ids:
		var node := tree.find_node(node_id)
		if node != null:
			nodes.append(node)
	return nodes


## Die Effekte der vergebenen Knoten, die zu einer Fähigkeit mit diesen Tags passen
## (`AbilityUpgradeEffect.applies_to_tags`).
static func active_effects_for_tags(
	tree: PassiveTree, allocated_ids: PackedStringArray, ability_tags: int
) -> Array[AbilityUpgradeEffect]:
	return AbilityStats.filter_by_tags(active_effects(tree, allocated_ids), ability_tags)


## Um wie viel Prozent die vergebenen Knoten den Aufsammelradius vergrößern.
static func get_pickup_radius_percent(tree: PassiveTree, allocated_ids: PackedStringArray) -> float:
	return (
		AbilityEffectTally
		. from_effects(active_effects(tree, allocated_ids))
		. pickup_radius_bonus_percent
	)


## Alle Effekte der vergebenen Knoten, ohne Filter nach Tags.
static func active_effects(
	tree: PassiveTree, allocated_ids: PackedStringArray
) -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = []
	for node_id in allocated_ids:
		var node := tree.find_node(node_id)
		if node != null:
			effects.append_array(node.effects)
	return effects


## Die Regeln aller vergebenen Knoten in der Reihenfolge der Eingabe (für `CharacterRules`).
static func collect_rules(
	tree: PassiveTree, allocated_ids: PackedStringArray
) -> Array[PassiveRuleDef]:
	var rules: Array[PassiveRuleDef] = []
	for node_id in allocated_ids:
		var node := tree.find_node(node_id)
		if node != null:
			rules.append_array(node.rules)
	return rules


static func _sum_blocks(
	tree: PassiveTree, allocated_ids: PackedStringArray, block_of: Callable
) -> StatBlock:
	var sum := StatBlock.new()
	for node_id in allocated_ids:
		var node := tree.find_node(node_id)
		if node == null:
			continue
		var block := block_of.call(node) as StatBlock
		for stat_key: Stats.StatKey in Stats.StatKey.values():
			sum.set_value(stat_key, sum.get_value(stat_key) + block.get_value(stat_key))
	return sum
