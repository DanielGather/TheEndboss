class_name TreeSockets
extends RefCounted
## Die Fassungen des Passivbaums als Träger von Relikten (PRD Stäbe/Runen/Passivbaum 7.7). Eine
## Fassung trägt genau ein 1×1-Relikt, die große Fassung (PRD Berufungen und Passivbaum 5.6) genau
## ein Relikt mit bis zu zwei Sockeln. Es steht in den `RelicHoldings.item_sockets` unter dem Halter
## "tree:<fassung>" und wirkt nur, solange der Knoten der Fassung vergeben ist; eine zurückgenommene
## Fassung behält ihr Relikt. Rein, kein I/O.

## Präfix des Halters einer Fassung in `RelicHoldings.item_sockets`.
const HOLDER_PREFIX: String = "tree:"
## Präfix des Knotens einer Fassung im Passivbaum.
const NODE_PREFIX: String = "socket:"
## So viele Sockel hat eine Fassung.
const SOCKET_COUNT: int = 1
## So viele Sockel hat die große Fassung (`PassiveSocketDef.accepts_large`): Platz für ein
## 1×2-Relikt.
const LARGE_SOCKET_COUNT: int = 2
## So viele Relikte trägt jede Fassung höchstens, auch die große.
const MAX_RELICS: int = 1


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
	return _find_def(holder, tree_config) != null


## So viele Sockel hat die Fassung dieses Halters (0, wenn es sie nicht gibt).
static func socket_count_of(holder: String, tree_config: PassiveTreeConfig) -> int:
	var socket := _find_def(holder, tree_config)
	if socket == null:
		return 0
	return LARGE_SOCKET_COUNT if socket.accepts_large else SOCKET_COUNT


## Ist der Knoten der Fassung vergeben?
static func is_allocated(holder: String, allocated_ids: PackedStringArray) -> bool:
	return allocated_ids.has(node_id_of(holder))


## Die Sockel dieser Fassung (einer) mit dem, was darin steckt; `null`, wenn es sie nicht gibt.
static func sockets_of(
	holder: String, relics: RelicHoldings, game_content: GameContent
) -> ItemSockets:
	var count := socket_count_of(holder, game_content.passive_tree)
	if count == 0:
		return null
	var sockets := ItemSockets.with_count(holder, count, relics, game_content)
	sockets.max_relics = MAX_RELICS
	return sockets


## Darf ein Relikt, das `socket_cost` Sockel belegt, in diese Fassung? Fehlschlag:
## PASSIVE_SOCKET_NOT_ALLOCATED oder RELIC_TOO_LARGE_FOR_TREE_SOCKET (größer als die Fassung). Für
## ein Item immer Erfolg.
static func check_target(
	holder: String,
	allocated_ids: PackedStringArray,
	socket_cost: int,
	tree_config: PassiveTreeConfig
) -> Outcome:
	if not is_holder(holder):
		return Outcome.success()
	if not is_allocated(holder, allocated_ids):
		return Outcome.failure(
			ErrorCodes.PASSIVE_SOCKET_NOT_ALLOCATED,
			"Vergib die Fassung erst im Passivbaum, dann nimmt sie ein Relikt an."
		)
	if socket_cost > maxi(socket_count_of(holder, tree_config), SOCKET_COUNT):
		return Outcome.failure(
			ErrorCodes.RELIC_TOO_LARGE_FOR_TREE_SOCKET,
			"In diese Fassung des Passivbaums passt nur ein 1×1-Relikt."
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


static func _find_def(holder: String, tree_config: PassiveTreeConfig) -> PassiveSocketDef:
	if tree_config == null or not is_holder(holder):
		return null
	return tree_config.find_socket(StringName(holder.trim_prefix(HOLDER_PREFIX)))
