class_name HealingFactorEffect
extends AbilityUpgradeEffect
## Weniger Heilung (Preis des Pakts Lebenspakt, PRD Karten, Builds und Entwicklungen 10.4): Jede
## Heilung der Figur im Lauf (Lebensraub, Regeneration, Heil-Karten) wird mit dem Faktor
## multipliziert, an einer Stelle (`PlayerVitals.heal`). Belohnungen (Heiltrank des Lauf-Endes)
## bleiben. Mehrere multiplizieren sich.

@export_group("Heilung")
## Faktor auf jede Heilung, über 0 und unter 1. Beispiel: 0,5 = Heilung halbiert.
@export var factor: float = 0.5


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.healing_factor *= factor


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_healing_factor(factor)


func validate() -> Array[String]:
	if not is_finite(factor) or factor <= 0.0 or factor >= 1.0:
		return ["factor muss über 0 und unter 1 liegen (ist %s)." % factor] as Array[String]
	return [] as Array[String]


func is_price() -> bool:
	return true
