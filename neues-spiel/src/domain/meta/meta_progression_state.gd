class_name MetaProgressionState
extends RefCounted
## Die Meta-Progression des Charakters (Charakter-Level und Passivbaum, seit 15.11.2026; vorher die
## Account-Meilensteine): die Gesamt-Kills über alle Läufe und Kämpfe, aus denen das Level kommt
## (`CharacterLevel`), und die vergebenen Knoten des Passivbaums. Freie Punkte stehen nicht hier,
## sie ergeben sich aus Level und Knoten (`PassiveAllocation.get_available_points`). Nach `create`
## nie verändert; jede Änderung gibt ein neues Objekt zurück.

## Gesamt-Kills (alle Fähigkeiten, Dungeon und Boss). Sinkt nie (außer bei einem Reset).
var total_kill_count: int
## Die vergebenen Knoten des Passivbaums (ohne den Start). Ob sie zum Baum passen, prüft
## `PassiveAllocation.keep_connected` beim Lesen im `GameState`.
var passive_node_ids: PackedStringArray = PackedStringArray()


static func create(
	kill_count: int, node_ids: PackedStringArray = PackedStringArray()
) -> MetaProgressionState:
	assert(kill_count >= 0, "Die Gesamt-Kills sind nie negativ: %d" % kill_count)
	var state := MetaProgressionState.new()
	state.total_kill_count = kill_count
	state.passive_node_ids = node_ids.duplicate()
	return state


static func create_empty() -> MetaProgressionState:
	return create(0)


func with_kill_count(kill_count: int) -> MetaProgressionState:
	return create(kill_count, passive_node_ids)


## Dieser Stand mit diesen vergebenen Knoten des Passivbaums.
func with_passive_nodes(node_ids: PackedStringArray) -> MetaProgressionState:
	return create(total_kill_count, node_ids)
