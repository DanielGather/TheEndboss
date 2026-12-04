class_name CritOnlyEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Alles auf Krit (PRD Kettenblitz/Pulsschlag 6, Etappe 9): Krits machen mehr
## Krit-Schaden, Treffer ohne Krit weniger Schaden. Steckt davor Kalte Präzision, wirkt diese Rune
## gar nicht: Es gilt die vordere. Zwei addieren ihren Zuschlag, der Abzug zählt einmal (der
## größte).

## Zuschlag auf den Krit-Schaden in Prozentpunkten (über 0). Beispiel: 60.
@export var crit_damage_bonus_percent: float = 40.0
## Abzug von Treffern ohne Krit in Prozent (0 bis 90). Beispiel: 30.
@export var non_crit_price_percent: float = 30.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	if tally.claim_crit_rule(TradeShape.CritRule.CRIT_ONLY):
		tally.add_crit_only(crit_damage_bonus_percent, non_crit_price_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_crit_only(crit_damage_bonus_percent, non_crit_price_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems(
		"crit_damage_bonus_percent", crit_damage_bonus_percent
	)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"non_crit_price_percent", non_crit_price_percent, 0.0, 90.0
		)
	)
	return problems


## Ohne den Abzug von Treffern ohne Krit (Entfesselt).
func without_price() -> AbilityUpgradeEffect:
	var free := duplicate() as CritOnlyEffect
	free.non_crit_price_percent = 0.0
	return free
