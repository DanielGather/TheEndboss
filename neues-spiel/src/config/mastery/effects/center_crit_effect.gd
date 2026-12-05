class_name CenterCritEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Schwerpunkt" (Rang 5, nur mit Implosion, Ersatz aus Etappe 0, PRD Talentbäume
## der Zauber 6): Der Mittelschlag der Implosion hat mehr Krit-Chance (nicht mit Kalter Präzision).

@export_group("Schwerpunkt")
## Prozentpunkte Krit-Chance mehr für den Mittelschlag (größer als 0, höchstens 100). Beispiel: 25.
@export var crit_points: float = 25.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.center_crit_points = maxf(talents.center_crit_points, crit_points)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_center_crit(crit_points)


func validate() -> Array[String]:
	return _find_percent_problems(crit_points)
