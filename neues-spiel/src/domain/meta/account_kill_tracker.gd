class_name AccountKillTracker
extends RefCounted
## Der Gesamt-Kill-Zähler des Charakter-Levels (PRD Account-Meilensteine 4.1, seit 15.11.2026 für
## das Level): Jeder Kill zählt, egal welche Fähigkeit, im Dungeon wie im Boss-Kampf. Zentral und
## testbar statt verteilt im Code.


## Die neue Summe nach einem Lauf oder Kampf mit `kills_this_run` Kills. Sie sinkt nie.
static func add_kills(current_total: int, kills_this_run: int) -> int:
	assert(kills_this_run >= 0, "Die Kills eines Laufs sind nie negativ: %d" % kills_this_run)
	return current_total + maxi(0, kills_this_run)
