class_name AvalancheEffect
extends AbilityUpgradeEffect
## Meisterkarte "Lawine" (nach Feuerwalze und Meisterkarte, PRD Talentbäume der Zauber 6): Die Walze
## geht weiter; auf Stufe 2 stößt sie jeden Getroffenen bis an ihr Ende (mit Schubwelle gilt der
## weitere Stoß).

@export_group("Lawine")
## Faktor auf die Reichweite der Walze (größer als 1). Beispiel: 2.
@export var reach_factor: float = 2.0
## Stößt die Walze jeden Getroffenen bis an ihr Ende?
@export var pushes_to_end: bool = false


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.avalanche_reach_factor = maxf(talents.avalanche_reach_factor, reach_factor)
	talents.avalanche_pushes_to_end = talents.avalanche_pushes_to_end or pushes_to_end


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_avalanche(reach_factor, pushes_to_end)


func validate() -> Array[String]:
	if not is_finite(reach_factor) or reach_factor <= 1.0:
		return ["reach_factor muss größer als 1 sein (ist %s)." % reach_factor] as Array[String]
	return [] as Array[String]
