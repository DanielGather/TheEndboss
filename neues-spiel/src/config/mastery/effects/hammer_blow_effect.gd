class_name HammerBlowEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Hammerschlag" (Rang 5 nach Donnerkeil, PRD Talentbäume der Zauber 5): Jeder
## weitere Einschlag des Donnerkeils in einem Wurf hat mehr Krit-Chance als der davor. Mit einer
## Rune ohne Krits (Kalte Präzision) wirkt es nicht.

@export_group("Hammerschlag")
## So viele Prozentpunkte Krit-Chance mehr als der Einschlag davor (größer als 0, höchstens 100).
## Beispiel: 10.
@export var crit_step_points: float = 10.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.crit_step_points = maxf(talents.crit_step_points, crit_step_points)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_hammer_blow(crit_step_points)


func validate() -> Array[String]:
	return _find_percent_problems(crit_step_points)
