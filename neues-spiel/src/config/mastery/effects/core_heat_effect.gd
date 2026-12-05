class_name CoreHeatEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Kernhitze" (Rang 2, PRD Talentbäume der Zauber 6; Ersatz aus Etappe 0): Der
## Zustand, den der Puls in der inneren Hälfte seines Radius auflegt, ist stärker (Brand; mit einer
## Wechsel-Rune Kälte oder Schock). Faktor auf die Zustandsstärke des Treffers.

@export_group("Kernhitze")
## So viel Prozent stärker ist der Zustand aus der inneren Hälfte (größer als 0). Beispiel: 50.
@export var status_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.inner_status_percent = maxf(talents.inner_status_percent, status_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.describe_core_heat(status_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("status_percent", status_percent)
