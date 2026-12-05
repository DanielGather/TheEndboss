class_name WorldThunderEffect
extends AbilityUpgradeEffect
## Meisterkarte "Weltendonner" (nach Donnerkeil und Meisterkarte, PRD Talentbäume der Zauber 5):
## Jeder Einschlag des Donnerkeils trifft zusätzlich alle anderen Gegner im Umkreis des ersten Ziels
## mit seinem Schaden (vor Krit, eigener Krit-Wurf), auf Stufe 2 in größerem Umkreis und stärker.

@export_group("Weltendonner")
## Umkreis um die Mitte des ersten Ziels in Einheiten (größer als 0); ein Gegner zählt, wenn sein
## Kreis ihn berührt. Beispiel: 90.
@export var radius_px: float = 90.0
## Zuschlag auf den Schaden im Umkreis in Prozent (0 oder mehr). Beispiel: 25.
@export var damage_bonus_percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.world_thunder_radius_px = maxf(talents.world_thunder_radius_px, radius_px)
	talents.world_thunder_bonus_percent = maxf(
		talents.world_thunder_bonus_percent, damage_bonus_percent
	)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_world_thunder(radius_px, damage_bonus_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("damage_bonus_percent", damage_bonus_percent)
	)
	return problems
