class_name ElementImprintBonusDef
extends CorruptionBonusDef
## Elementgeprägt (PRD Barriere/Schwarzglut/Verderben 6.4): Ein Anteil jedes Treffers kommt
## zusätzlich als Schaden des beim Verderben gewürfelten Elements und legt dessen Zustand auf. Ist
## es das Element des Zaubers, macht der Treffer stattdessen so viel mehr Schaden (kein zweiter
## Zustand).

@export_group("Elementgeprägt")
## Anteil des Treffers, der zusätzlich als Schaden des gewürfelten Elements kommt, in Prozent
## (über 0). Beispiel: 20.
@export var damage_share_percent: float = 20.0


func add_to(shape: CorruptionShape, element: Element.Kind) -> void:
	shape.add_imprint(element, damage_share_percent / 100.0)


func get_placeholder_values() -> Dictionary[String, String]:
	return {"percent": _format(damage_share_percent)}


func validate() -> Array[String]:
	var problems := super()
	problems.append_array(
		_find_positive_percent_problems("damage_share_percent", damage_share_percent)
	)
	return problems
