class_name TreasureGoblinStats
extends RefCounted
## Die Schatz-Goblins des Charakters (PRD_Beute_Fortschrittskette 7.5): wie viele erschienen, erlegt
## und entkommen sind, über alle Läufe (in `AccountStats`) oder in einem Lauf (für die Buchung).
## Nach `create` nie verändert; die Zähler sind nie negativ.

## Erschienen.
var seen: int
## Erlegt.
var killed: int
## Entkommen.
var escaped: int


static func create(
	seen_count: int = 0, killed_count: int = 0, escaped_count: int = 0
) -> TreasureGoblinStats:
	assert(seen_count >= 0 and killed_count >= 0 and escaped_count >= 0, "Nie negativ.")
	var stats := TreasureGoblinStats.new()
	stats.seen = seen_count
	stats.killed = killed_count
	stats.escaped = escaped_count
	return stats


## Diese Zähler plus die eines Laufs.
func added(run: TreasureGoblinStats) -> TreasureGoblinStats:
	return create(seen + run.seen, killed + run.killed, escaped + run.escaped)
