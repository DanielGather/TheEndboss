class_name SunWheelWordEffect
extends RuneWordEffect
## Runenwort Sonnenrad (Feuerring → Schnelle Geschosse, PRD 6.3): Die Geschosse des Rings fliegen in
## einer Spirale nach außen (sie halten einen festen Winkel zur Richtung weg vom Abschussort) und
## durchschlagen auf dem Weg mehr Gegner.

## Winkel zwischen Flugrichtung und der Richtung weg vom Abschussort in Grad (über 0, unter 90;
## größer = engere Spirale). Beispiel: 55.
@export var spiral_angle_deg: float = 55.0
## So viele Gegner durchschlägt jedes Geschoss des Rings zusätzlich (ab 1). Beispiel: 2.
@export var extra_pierce: int = 2


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.rune_words.set_sun_wheel(spiral_angle_deg, extra_pierce)


func _get_values() -> Dictionary[String, float]:
	return {"pierce": float(extra_pierce)}


func validate() -> Array[String]:
	var problems := _find_format_problems()
	if spiral_angle_deg <= 0.0 or spiral_angle_deg >= 90.0:
		problems.append("spiral_angle_deg muss über 0 und unter 90 liegen.")
	if extra_pierce < 1:
		problems.append("extra_pierce muss mindestens 1 sein.")
	return problems
