class_name GearStaffDropDef
extends Resource
## Ein Stab, der in einem Dungeon fallen kann, und ab welcher Stufe (PRD Item-Affixe 4.8).

## Die ID des Stabs. Pflicht.
@export var item_id: String = ""
## Ab dieser Dungeon-Stufe kann er fallen (mindestens 1).
@export var from_tier: int = 1
## Gewicht unter den Stäben, die auf einer Stufe fallen können (über 0).
@export var weight: float = 1.0


func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.strip_edges().is_empty():
		problems.append("item_id darf nicht leer sein.")
	if from_tier < 1:
		problems.append("from_tier muss mindestens 1 sein (ist %d)." % from_tier)
	problems.append_array(ConfigChecks.find_positive_problems("weight", weight))
	return problems
