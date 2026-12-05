class_name ShieldSparkBonusDef
extends CorruptionBonusDef
## Schildfunke (PRD Barriere/Schwarzglut/Verderben 6.4): Ein Kill des Zaubers (im Boss-Kampf jeder
## Krit) gibt einen Anteil der vollen Barriere zurück, höchstens so oft je Sekunde. Ohne Barriere
## wirkt er nicht.

@export_group("Schildfunke")
## Anteil der vollen Barriere je Auslöser in Prozent (über 0). Beispiel: 2.
@export var barrier_percent: float = 2.0
## Höchstens so viele Auslöser je Sekunde (mindestens 1). Beispiel: 5.
@export var max_triggers_per_second: int = 5


func add_to(shape: CorruptionShape, _element: Element.Kind) -> void:
	shape.barrier_per_trigger += barrier_percent / 100.0
	shape.barrier_triggers_per_second = maxi(
		shape.barrier_triggers_per_second, max_triggers_per_second
	)


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"percent": _format(barrier_percent),
		"per_second": str(max_triggers_per_second),
	}


func validate() -> Array[String]:
	var problems := super()
	problems.append_array(_find_positive_percent_problems("barrier_percent", barrier_percent))
	if max_triggers_per_second < 1:
		problems.append(
			"max_triggers_per_second muss mindestens 1 sein (ist %d)." % max_triggers_per_second
		)
	return problems
