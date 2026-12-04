class_name NoCritEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Kalte Präzision (PRD Kettenblitz/Pulsschlag 6, Etappe 9): mehr Schaden, aber
## der Zauber trifft nie kritisch, auch nicht nach einem Blink (Blinkfeuer). Steckt davor Alles auf
## Krit, wirkt diese Rune gar nicht (auch ihr Schaden nicht): Es gilt die vordere.

## Zuschlag auf den Schaden in Prozent (über 0). Beispiel: 30.
@export var damage_bonus_percent: float = 20.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	if tally.claim_crit_rule(TradeShape.CritRule.NO_CRIT):
		tally.add_damage_bonus(damage_bonus_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_no_crit(damage_bonus_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("damage_bonus_percent", damage_bonus_percent)
