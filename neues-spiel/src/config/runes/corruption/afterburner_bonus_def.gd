class_name AfterburnerBonusDef
extends CorruptionBonusDef
## Nachbrenner (PRD Barriere/Schwarzglut/Verderben 6.4): Die Zustände, die der Zauber auflegt
## (Brand, Schock, Einfrieren, im Boss-Kampf Spröde), halten länger.

@export_group("Nachbrenner")
## So viel Prozent länger halten die Zustände dieses Zaubers (über 0). Beispiel: 50.
@export var duration_bonus_percent: float = 50.0


func add_to(shape: CorruptionShape, _element: Element.Kind) -> void:
	shape.condition_duration_factor += duration_bonus_percent / 100.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {"percent": _format(duration_bonus_percent)}


func validate() -> Array[String]:
	var problems := super()
	problems.append_array(
		_find_positive_percent_problems("duration_bonus_percent", duration_bonus_percent)
	)
	return problems
