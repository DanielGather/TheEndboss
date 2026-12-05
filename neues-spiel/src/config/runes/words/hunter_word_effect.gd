class_name HunterWordEffect
extends RuneWordEffect
## Runenwort Jägerinstinkt (Zielsuche → Durchbohren, PRD 6.3): Nach jedem Durchschlag dreht das
## Geschoss sofort zum nächsten Gegner, den es noch nicht getroffen hat, und macht ab da mehr
## Schaden (je Durchschlag wieder mehr).

## So viel Prozent mehr Schaden je Durchschlag (über 0; sie addieren sich). Beispiel: 10.
@export var damage_percent_per_pierce: float = 10.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.rune_words.set_hunt(damage_percent_per_pierce)


func _get_values() -> Dictionary[String, float]:
	return {"percent": damage_percent_per_pierce}


func validate() -> Array[String]:
	var problems := _find_format_problems()
	problems.append_array(
		ConfigChecks.find_positive_problems("damage_percent_per_pierce", damage_percent_per_pierce)
	)
	return problems
