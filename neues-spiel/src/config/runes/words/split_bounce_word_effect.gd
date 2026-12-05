class_name SplitBounceWordEffect
extends RuneWordEffect
## Runenwort Querschläger (Abpraller → Mehrfachprojektile, PRD 6.3): Beim ersten Abprallen teilt
## sich das Geschoss; die Teile fliegen gefächert weiter, mit dem Schaden des Geschosses.

## So viele zusätzliche Teile entstehen beim ersten Abprallen (ab 1; 1 = das Geschoss teilt sich in
## zwei). Beispiel: 1.
@export var extra_copies: int = 1
## Winkel zwischen zwei benachbarten Teilen in Grad (über 0). Beispiel: 30.
@export var spread_deg: float = 30.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.rune_words.set_split_bounce(extra_copies, spread_deg)


func _get_values() -> Dictionary[String, float]:
	return {"parts": float(extra_copies + 1)}


func validate() -> Array[String]:
	var problems := _find_format_problems()
	if extra_copies < 1:
		problems.append("extra_copies muss mindestens 1 sein.")
	problems.append_array(ConfigChecks.find_positive_problems("spread_deg", spread_deg))
	return problems
