class_name AbilityDisplay
extends Resource
## Wie eine Fähigkeit des Dungeons in der Fähigkeiten-Leiste und im Infokasten heißt und aussieht
## (neu, ohne Vorbild in der Referenz): Name, Beschreibung und die Farbe des gezeichneten Symbols
## (`AbilityIcon`). Die Zahlen der Fähigkeit stehen nicht hier, sie kommen aus den Stats.

## Name der Fähigkeit.
@export var display_name: String = ""
## Was die Fähigkeit tut, in einem oder zwei Sätzen (Infokasten).
@export_multiline var description: String = ""
## Womit man die Fähigkeit verbessert (Upgrades und Werte), kurz. Erscheint im Infokasten und
## in den Dungeon-Regeln.
@export_multiline var upgrade_hint: String = ""
## Farbe des Symbols und des Namens im Infokasten.
@export var color: Color = Color.WHITE


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if description.strip_edges().is_empty():
		problems.append("description fehlt.")
	if upgrade_hint.strip_edges().is_empty():
		problems.append("upgrade_hint fehlt.")
	return problems
