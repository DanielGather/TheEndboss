class_name EdgeGlowEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Randglut" (Rang 3, PRD Talentbäume der Zauber 6): Der Rand des Pulses macht
## mehr Schaden als in der Config (`PulseConfig.edge_damage_percent`), dazwischen linear.

@export_group("Randglut")
## Schaden am Rand in Prozent des Schadens in der Mitte (größer als 0, höchstens 100). Beispiel: 75.
@export var edge_damage_percent: float = 75.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.edge_damage_percent = maxf(talents.edge_damage_percent, edge_damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.describe_edge_glow(edge_damage_percent)


func validate() -> Array[String]:
	return _find_percent_problems(edge_damage_percent)
