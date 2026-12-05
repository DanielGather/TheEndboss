class_name PulsePushEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Schubwelle" (Rang 2, PRD Talentbäume der Zauber 6): Der Puls stößt jeden
## getroffenen Gegner von der Mitte weg. Mit der Rune Strudel zählen Stoß und Zug zusammen.

@export_group("Schubwelle")
## So weit stößt der Puls jeden Getroffenen weg, in Einheiten (größer als 0). Beispiel: 40.
@export var push_px: float = 40.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.pulse_talents.push_px = maxf(tally.pulse_talents.push_px, push_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.describe_push(push_px)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("push_px", push_px)
