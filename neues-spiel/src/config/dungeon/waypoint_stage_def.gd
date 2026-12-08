class_name WaypointStageDef
extends Resource
## Eine Wegmarke (PRD Karten, Builds und Entwicklungen 10.1): auf welchem Level sie kommt und welche
## Art von Optionen sie anbietet. Startwerte: 10 Pfade, 20 Schlüsselsteine, 30, 40 und 50 Pakte;
## Daniel passt die Liste nach seinen Tests zum Lauf-Level an.

## Auf diesem Spieler-Level im Lauf öffnet sich die Wegmarke (vor dem normalen Level-up). Beispiel:
## 10.
@export var level: int = 10
## Die Art der angebotenen Optionen. Beispiel: PATH.
@export var kind: WaypointOption.Kind = WaypointOption.Kind.PATH
## Der Titel des Fensters. Beispiel: „Wähle deinen Pfad“.
@export var title: String = ""


func validate() -> Array[String]:
	var problems: Array[String] = []
	if level < 2:
		problems.append("level muss mindestens 2 sein (ist %d)." % level)
	if kind == WaypointOption.Kind.FILLER:
		problems.append("Eine Wegmarke bietet keine Füll-Optionen als Art an.")
	if title.is_empty():
		problems.append("title fehlt.")
	return problems
