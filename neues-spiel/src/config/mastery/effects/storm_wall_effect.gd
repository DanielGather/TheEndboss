class_name StormWallEffect
extends AbilityUpgradeEffect
## Meisterkarte "Sturmwand" (nach Gewitterwand und Meisterkarte, PRD Talentbäume der Zauber 5): Die
## Linie der Gewitterwand geht in beide Richtungen, auch hinter die Figur und zwischen Figur und
## Ziel; auf Stufe 2 nehmen die Gegner in ihr mehr Schaden.

@export_group("Sturmwand")
## Schaden jedes Gegners in der Linie in Prozent des ersten Einschlags (größer als 0); gilt, wenn
## größer als bei der Gewitterwand. Beispiel: 85.
@export var damage_percent: float = 70.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.wall_both_directions = true
	talents.wall_percent = maxf(talents.wall_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_storm_wall(damage_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("damage_percent", damage_percent)
