class_name TreeSockets
extends RefCounted
## Die Fassungen des Passivbaums als Träger von Relikten (PRD Stäbe/Runen/Passivbaum 7.7). Eine
## Fassung trägt genau ein 1×1-Relikt. Es steht in den `RelicHoldings.item_sockets` unter dem Halter
## "tree:<fassung>" und wirkt nur, solange der Knoten der Fassung vergeben ist; eine zurückgenommene
## Fassung behält ihr Relikt. Rein, kein I/O.

## Präfix des Halters einer Fassung in `RelicHoldings.item_sockets`.
const HOLDER_PREFIX: String = "tree:"
## Präfix des Knotens einer Fassung im Passivbaum.
const NODE_PREFIX: String = "socket:"
## So viele Sockel hat eine Fassung.
const SOCKET_COUNT: int = 1


## Der Halter dieser Fassung (`PassiveSocketDef.id`).
static func holder_id(socket_id: StringName) -> String:
	return HOLDER_PREFIX + String(socket_id)


## Ist das der Halter einer Fassung (und kein Item)?
static func is_holder(instance_id: String) -> bool:
	return instance_id.begins_with(HOLDER_PREFIX)


## Der Knoten im Passivbaum zu diesem Halter.
static func node_id_of(holder: String) -> String:
	return NODE_PREFIX + holder.trim_prefix(HOLDER_PREFIX)


## Gibt es die Fassung dieses Halters in der Config?
static func is_known(holder: String, tree_config: PassiveTreeConfig) -> bool:
	if tree_config == null or not is_holder(holder):
		return false
	var socket_id := holder.trim_prefix(HOLDER_PREFIX)
	for socket in tree_config.sockets:
		if socket != null and String(socket.id) == socket_id:
			return true
	return false


## Ist der Knoten der Fassung vergeben?
static func is_allocated(holder: String, allocated_ids: PackedStringArray) -> bool:
	return allocated_ids.has(node_id_of(holder))


## Die Sockel dieser Fassung (einer) mit dem, was darin steckt; `null`, wenn es sie nicht gibt.
static func sockets_of(
	holder: String, relics: RelicHoldings, game_content: GameContent
) -> ItemSockets:
	if not is_known(holder, game_content.passive_tree):
		return null
	return ItemSockets.with_count(holder, SOCKET_COUNT, relics, game_content)


## Darf ein Relikt, das `socket_cost` Sockel belegt, in diese Fassung? Fehlschlag:
## PASSIVE_SOCKET_NOT_ALLOCATED oder RELIC_TOO_LARGE_FOR_TREE_SOCKET. Für ein Item immer Erfolg.
static func check_target(
	holder: String, allocated_ids: PackedStringArray, socket_cost: int
) -> Outcome:
	if not is_holder(holder):
		return Outcome.success()
	if not is_allocated(holder, allocated_ids):
		return Outcome.failure(
			ErrorCodes.PASSIVE_SOCKET_NOT_ALLOCATED,
			"Vergib die Fassung erst im Passivbaum, dann nimmt sie ein Relikt an."
		)
	if socket_cost > SOCKET_COUNT:
		return Outcome.failure(
			ErrorCodes.RELIC_TOO_LARGE_FOR_TREE_SOCKET,
			"In eine Fassung des Passivbaums passt nur ein 1×1-Relikt."
		)
	return Outcome.success()


## Die Relikte der vergebenen Fassungen, wie sie in einen Dungeon-Lauf gehen (zusammen mit denen
## der Items: gleiche Relikte wirken einmal, es zählt der beste Wurf).
static func collect_active(
	relics: RelicHoldings, allocated_ids: PackedStringArray, game_content: GameContent
) -> Array[ActiveRelic]:
	var active: Array[ActiveRelic] = []
	if game_content.passive_tree == null:
		return active
	for socket in game_content.passive_tree.sockets:
		var holder := holder_id(socket.id)
		if not is_allocated(holder, allocated_ids):
			continue
		var sockets := sockets_of(holder, relics, game_content)
		for index in sockets.minted.size():
			var relic := game_content.relics.get_relic(sockets.minted[index].relic_id)
			if relic != null:
				active.append(
					ActiveRelic.create(
						relic, sockets.minted[index].rolls_t, holder, sockets.fits[index]
					)
				)
	return active
