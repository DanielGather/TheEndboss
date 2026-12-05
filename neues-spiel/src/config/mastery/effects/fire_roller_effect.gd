class_name FireRollerEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Feuerwalze" (Rang 4, Form, PRD Talentbäume der Zauber 6): Der Puls ist kein
## Kreis mehr, sondern ein Halbkreis in Laufrichtung (die letzte Richtung, in die die Figur gelaufen
## ist) mit mehr Reichweite. Der Dornenschlag bleibt ein Kreis.

@export_group("Feuerwalze")
## Zuschlag auf die Reichweite des Pulses in Prozent (größer als 0). Beispiel: 60.
@export var reach_percent: float = 60.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.form = PulseTalents.Form.FIRE_ROLLER
	talents.roller_reach_percent = maxf(talents.roller_reach_percent, reach_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_fire_roller(reach_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("reach_percent", reach_percent)
