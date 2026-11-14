class_name MilestoneDef
extends Resource
## Ein Meilenstein (PRD Account-Meilensteine 4.2): Ab dieser Zahl Gesamt-Kills gibt es Punkte, die
## der Spieler frei auf die Boni verteilt.

## Gesamt-Kills (alle Fähigkeiten, Dungeon und Boss), ab denen der Meilenstein erreicht ist
## (mindestens 1). Beispiel: 1000.
@export var required_kills: int = 10
## Punkte, die er gutschreibt (mindestens 1). Beispiel: 2.
@export var points_awarded: int = 1


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if required_kills < 1:
		problems.append("required_kills muss mindestens 1 sein (ist %d)." % required_kills)
	if points_awarded < 1:
		problems.append("points_awarded muss mindestens 1 sein (ist %d)." % points_awarded)
	return problems
