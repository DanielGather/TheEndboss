class_name DungeonUnlockRequirement
extends Resource
## Was geschafft sein muss, damit ein Dungeon freigeschaltet ist (`unlockRequirement` in
## PRD_Dungeon_Skalierung 10). Beispiel: Der Turm der Kultisten braucht Krypta Stufe 5.

@export_group("Voraussetzung")
## ID des Dungeons, in dem etwas geschafft sein muss (z. B. "crypt"). Pflicht; ob es ihn gibt,
## prüft `DungeonContent`.
@export var dungeon_id: String = ""
## Die Stufe, die dort mindestens geschafft sein muss (mindestens 1). Beispiel: 5.
@export var tier: int = 1


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if dungeon_id.is_empty():
		problems.append("dungeon_id fehlt.")
	if tier < 1:
		problems.append("tier muss mindestens 1 sein (ist %d)." % tier)
	return problems
