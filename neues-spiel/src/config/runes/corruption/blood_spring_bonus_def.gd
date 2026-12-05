class_name BloodSpringBonusDef
extends CorruptionBonusDef
## Blutquell (PRD Barriere/Schwarzglut/Verderben 6.4): Ein Kill des Zaubers (im Boss-Kampf jeder
## Krit) heilt einen Anteil des maximalen Lebens, höchstens so oft je Sekunde. Die Heilung läuft
## wie jede durch `PlayerVitals.heal` (Heilungsminderung gilt).

@export_group("Blutquell")
## Anteil des maximalen Lebens je Auslöser in Prozent (über 0). Beispiel: 1.
@export var heal_percent: float = 1.0
## Höchstens so viele Auslöser je Sekunde (mindestens 1). Beispiel: 5.
@export var max_triggers_per_second: int = 5


func add_to(shape: CorruptionShape, _element: Element.Kind) -> void:
	shape.heal_per_trigger += heal_percent / 100.0
	shape.heal_triggers_per_second = maxi(shape.heal_triggers_per_second, max_triggers_per_second)


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"percent": _format(heal_percent),
		"per_second": str(max_triggers_per_second),
	}


func validate() -> Array[String]:
	var problems := super()
	problems.append_array(_find_positive_percent_problems("heal_percent", heal_percent))
	if max_triggers_per_second < 1:
		problems.append(
			"max_triggers_per_second muss mindestens 1 sein (ist %d)." % max_triggers_per_second
		)
	return problems
