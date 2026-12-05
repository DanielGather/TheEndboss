class_name MaelstromWordEffect
extends RuneWordEffect
## Runenwort Mahlstrom (Strudel → Sammellinse, PRD 6.3): Gegner in der inneren Hälfte einer Fläche
## des Zaubers (Puls des Pulsschlags, Explosion der Runenmine) nehmen von ihr mehr Schaden. Innen
## ist, wessen nächster Punkt höchstens `inner_share` des Radius von der Mitte entfernt ist.

## So viel Prozent mehr Schaden innen (über 0). Beispiel: 30.
@export var damage_bonus_percent: float = 30.0
## Welcher Anteil des Radius innen ist (über 0, höchstens 1). Beispiel: 0.5.
@export var inner_share: float = 0.5


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.rune_words.set_maelstrom(inner_share, damage_bonus_percent)


func _get_values() -> Dictionary[String, float]:
	return {"percent": damage_bonus_percent}


func validate() -> Array[String]:
	var problems := _find_format_problems()
	problems.append_array(
		ConfigChecks.find_positive_problems("damage_bonus_percent", damage_bonus_percent)
	)
	problems.append_array(ConfigChecks.find_range_problems("inner_share", inner_share, 0.001, 1.0))
	return problems
