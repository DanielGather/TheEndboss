class_name MetaProgressionState
extends RefCounted
## Die Meta-Progression des Charakters (Charakter-Level und Passivbaum, seit 15.11.2026; vorher die
## Account-Meilensteine): die Gesamt-Kills über alle Läufe und Kämpfe, aus denen das Level kommt
## (`CharacterLevel`), und die vergebenen Knoten des Passivbaums. Freie Punkte stehen nicht hier,
## sie ergeben sich aus Level und Knoten (`PassiveAllocation.get_available_points`). Dazu seit
## Schema 16 die Zähler des Pech-Ausgleichs der Beute und seit Schema 17 der Merker, ob das erste
## Eisenerz gefunden ist (PRD_Beute_Fortschrittskette 5 und 6); sie stehen hier statt als eigene
## Felder im `SaveData`, weil sie wie Level und Baum über alle Läufe gelten.
## Nach `create` nie verändert; jede Änderung gibt ein neues Objekt zurück.

## Gesamt-Kills (alle Fähigkeiten, Dungeon und Boss). Sinkt nie (außer bei einem Reset).
var total_kill_count: int
## Die vergebenen Knoten des Passivbaums (ohne den Start). Ob sie zum Baum passen, prüft
## `PassiveAllocation.keep_connected` beim Lesen im `GameState`.
var passive_node_ids: PackedStringArray = PackedStringArray()
## Fehlversuche je Schlüssel des Pech-Ausgleichs (nur Regeln mit `persistent`). Ob es die Regel
## noch gibt, prüft `PityState.create`; ein Schlüssel ohne Eintrag steht auf 0.
var loot_pity: Dictionary[String, int] = {}
## Ist das erste Eisenerz schon gefunden (der Einmal-Hinweis gezeigt)?
var first_iron_found: bool = false


static func create(
	kill_count: int,
	node_ids: PackedStringArray = PackedStringArray(),
	pity_misses: Dictionary[String, int] = {},
	has_found_first_iron: bool = false
) -> MetaProgressionState:
	assert(kill_count >= 0, "Die Gesamt-Kills sind nie negativ: %d" % kill_count)
	var state := MetaProgressionState.new()
	state.total_kill_count = kill_count
	state.passive_node_ids = node_ids.duplicate()
	state.loot_pity = pity_misses.duplicate()
	state.first_iron_found = has_found_first_iron
	return state


static func create_empty() -> MetaProgressionState:
	return create(0)


func with_kill_count(kill_count: int) -> MetaProgressionState:
	return create(kill_count, passive_node_ids, loot_pity, first_iron_found)


## Dieser Stand mit diesen vergebenen Knoten des Passivbaums.
func with_passive_nodes(node_ids: PackedStringArray) -> MetaProgressionState:
	return create(total_kill_count, node_ids, loot_pity, first_iron_found)


## Dieser Stand mit diesen Zählern des Pech-Ausgleichs (`PityState.get_persistent_misses`).
func with_loot_pity(pity_misses: Dictionary[String, int]) -> MetaProgressionState:
	return create(total_kill_count, passive_node_ids, pity_misses, first_iron_found)


## Dieser Stand mit gefundenem erstem Eisenerz.
func with_first_iron_found() -> MetaProgressionState:
	return create(total_kill_count, passive_node_ids, loot_pity, true)
