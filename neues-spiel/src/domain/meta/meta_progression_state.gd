class_name MetaProgressionState
extends RefCounted
## Der Fortschritt der Account-Meilensteine (PRD Account-Meilensteine 4.4): die Gesamt-Kills über
## alle Läufe und Kämpfe und die Punkte, die in jeden Bonus verteilt sind. Freie Punkte stehen
## nicht hier, sie ergeben sich aus Kills und Config (`MilestoneCalc.get_available_points`). Nach
## `create` nie verändert; jede Änderung gibt ein neues Objekt zurück.

## Gesamt-Kills (alle Fähigkeiten, Dungeon und Boss). Sinkt nie (außer bei einem Reset, den die
## Config erlaubt).
var total_kill_count: int
## Verteilte Punkte je Charakterwert. Ein Wert ohne Eintrag hat 0 Punkte; ein Eintrag ist nie 0.
var invested_points: Dictionary[Stats.StatKey, int]


static func create(
	kill_count: int, points: Dictionary[Stats.StatKey, int] = {}
) -> MetaProgressionState:
	assert(kill_count >= 0, "Die Gesamt-Kills sind nie negativ: %d" % kill_count)
	var state := MetaProgressionState.new()
	state.total_kill_count = kill_count
	state.invested_points = {}
	for stat in points:
		assert(points[stat] >= 0, "Verteilte Punkte sind nie negativ: %d" % points[stat])
		if points[stat] > 0:
			state.invested_points[stat] = points[stat]
	return state


static func create_empty() -> MetaProgressionState:
	return create(0)


## Die Punkte in diesem Wert (0 ohne Eintrag).
func get_invested(stat: Stats.StatKey) -> int:
	return invested_points.get(stat, 0)


## Alle verteilten Punkte zusammen.
func get_invested_total() -> int:
	var total := 0
	for stat in invested_points:
		total += invested_points[stat]
	return total


func with_kill_count(kill_count: int) -> MetaProgressionState:
	return create(kill_count, invested_points)


## Dieser Stand mit `points` Punkten in diesem Wert (0 nimmt den Eintrag weg).
func with_invested(stat: Stats.StatKey, points: int) -> MetaProgressionState:
	var new_points: Dictionary[Stats.StatKey, int] = invested_points.duplicate()
	new_points[stat] = points
	return create(total_kill_count, new_points)
