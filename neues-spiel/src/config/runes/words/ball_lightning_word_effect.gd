class_name BallLightningWordEffect
extends RuneWordEffect
## Runenwort Kugelblitz (Überspannung → Gabelblitz, PRD 6.3): Wo ein Zweig der Kette endet (der
## letzte Sprung des Blitzes und jeder Gabel), explodiert er und trifft alle Ziele im Umkreis mit
## einem Anteil dieses letzten Treffers (ohne Krit).

## Umkreis der Explosion (über 0). Beispiel: 80.
@export var radius_px: float = 80.0
## Schaden der Explosion in Prozent des letzten Treffers (über 0). Beispiel: 50.
@export var damage_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.rune_words.set_ball_lightning(radius_px, damage_percent)


func _get_values() -> Dictionary[String, float]:
	return {"radius": radius_px, "percent": damage_percent}


func validate() -> Array[String]:
	var problems := _find_format_problems()
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	problems.append_array(ConfigChecks.find_positive_problems("damage_percent", damage_percent))
	return problems
