class_name ReturnStrikeEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Rückschlag" (Rang 3 nach Leitfähig, PRD Talentbäume der Zauber 5): Am Ende
## der Hauptkette springt der Blitz zum ersten Ziel zurück und trifft es noch einmal
## (`ChainLightningPath.add_return_strike`). Nur wenn die Kette gesprungen ist; einmal je Wurf.

@export_group("Rückschlag")
## Schaden des Rücksprungs in Prozent des ersten Einschlags vor Krit (größer als 0, höchstens 100).
## Beispiel: 50.
@export var return_damage_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.chain_talents.return_damage_percent = maxf(
		tally.chain_talents.return_damage_percent, return_damage_percent
	)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_return_strike(return_damage_percent)


func validate() -> Array[String]:
	return _find_percent_problems(return_damage_percent)
