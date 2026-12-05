class_name MineThrowEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Minenwurf" (Rang 2, PRD Talentbäume der Zauber 7.4): Die Mine landet nicht
## unter der Figur, sondern bis zu einer Weite zum nächsten Gegner hin. Der ausgelöste Zweitzauber
## liegt schon am Ziel.

@export_group("Minenwurf")
## So weit landet die Mine höchstens zum nächsten Gegner hin (größer als 0). Beispiel: 120.
@export var range_px: float = 120.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.throw_range_px = maxf(talents.throw_range_px, range_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.describe_throw(range_px)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("range_px", range_px)
