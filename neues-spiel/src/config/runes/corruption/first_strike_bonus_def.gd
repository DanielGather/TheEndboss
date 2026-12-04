class_name FirstStrikeBonusDef
extends CorruptionBonusDef
## Erstschlag (PRD Barriere/Schwarzglut/Verderben 6.4): mehr Schaden gegen Gegner mit vollem Leben.

@export_group("Erstschlag")
## Zuschlag auf den Schaden gegen Gegner mit vollem Leben in Prozent (über 0). Beispiel: 40.
@export var damage_bonus_percent: float = 40.0


func add_to(shape: CorruptionShape, _element: Element.Kind) -> void:
	shape.full_life_damage_bonus += damage_bonus_percent / 100.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {"percent": _format(damage_bonus_percent)}


func validate() -> Array[String]:
	var problems := super()
	problems.append_array(
		_find_positive_percent_problems("damage_bonus_percent", damage_bonus_percent)
	)
	return problems
