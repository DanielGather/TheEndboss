class_name GearPieceWeight
extends Resource
## Ein Teil, das in einem Dungeon fallen kann, mit seinem Gewicht (PRD Item-Affixe 4.6).

## Die ID des Rüstungs- oder Schmuckteils. Pflicht.
@export var item_id: String = ""
## Gewicht beim Ziehen (über 0).
@export var weight: float = 1.0


func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.strip_edges().is_empty():
		problems.append("item_id darf nicht leer sein.")
	problems.append_array(ConfigChecks.find_positive_problems("weight", weight))
	return problems
