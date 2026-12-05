class_name WorldHeartWordEffect
extends RuneWordEffect
## Runenwort Weltenherz (Ausdehnung → Verweilen → Pulsieren, PRD 6.3): Liegengebliebene Flächen (der
## Boden der Rune Verweilen) wachsen, solange sie liegen: je Sekunde um einen Anteil ihres
## Radius beim Legen.

## So viel Prozent ihres Radius beim Legen wächst die Fläche je Sekunde (über 0). Beispiel: 20.
@export var growth_percent_per_s: float = 20.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.rune_words.set_ground_growth(growth_percent_per_s)


func _get_values() -> Dictionary[String, float]:
	return {"percent": growth_percent_per_s}


func validate() -> Array[String]:
	var problems := _find_format_problems()
	problems.append_array(
		ConfigChecks.find_positive_problems("growth_percent_per_s", growth_percent_per_s)
	)
	return problems
