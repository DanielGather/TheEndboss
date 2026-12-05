class_name SwellEffect
extends AbilityUpgradeEffect
## Meisterkarte "Vielklang" (nach Zwillingspuls und Meisterkarte, PRD Talentbäume der Zauber 6):
## Jeder Puls eines Wurfs ist größer als der davor; auf Stufe 2 auch stärker.

@export_group("Vielklang")
## So viel Prozent größer als der vorige ist jeder weitere Puls (größer als 0). Beispiel: 25.
@export var radius_step_percent: float = 25.0
## So viel Prozent mehr Schaden als der vorige macht jeder weitere Puls (0 oder mehr). Beispiel: 15.
@export var damage_step_percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.swell_radius_percent = maxf(talents.swell_radius_percent, radius_step_percent)
	talents.swell_damage_percent = maxf(talents.swell_damage_percent, damage_step_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_swell(radius_step_percent, damage_step_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_step_percent", radius_step_percent)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("damage_step_percent", damage_step_percent)
	)
	return problems
