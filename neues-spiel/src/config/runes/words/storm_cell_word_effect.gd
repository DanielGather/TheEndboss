class_name StormCellWordEffect
extends RuneWordEffect
## Runenwort Gewitterzelle (Blitzwechsel → Durchbohren, PRD 6.3): Stirbt ein geschockter Gegner,
## springt ein Blitz mit einem Anteil des letzten Treffers zum nächsten Gegner, höchstens so oft je
## Sekunde. Ein solcher Blitz löst keinen weiteren aus.

## Schaden des Blitzes in Prozent des letzten Treffers am Gestorbenen (über 0). Beispiel: 50.
@export var damage_percent: float = 50.0
## Höchstens so viele Blitze je Sekunde (ab 1). Beispiel: 4.
@export var max_per_second: int = 4
## So weit springt der Blitz höchstens (Abstand der Kreise, über 0). Beispiel: 250.
@export var jump_radius_px: float = 250.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.rune_words.set_storm_cell(damage_percent, max_per_second, jump_radius_px)


func _get_values() -> Dictionary[String, float]:
	return {"percent": damage_percent, "per_second": float(max_per_second)}


func validate() -> Array[String]:
	var problems := _find_format_problems()
	problems.append_array(ConfigChecks.find_positive_problems("damage_percent", damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("jump_radius_px", jump_radius_px))
	if max_per_second < 1:
		problems.append("max_per_second muss mindestens 1 sein.")
	return problems
