class_name MineTriggerRadiusEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Stolperdraht" (Rang 1, PRD Talentbäume der Zauber 7.4): Der Kontaktkreis jeder
## Mine ist größer: Gegner zünden sie früher (auch der ausgelöste Zweitzauber).

@export_group("Stolperdraht")
## So viel Prozent größer ist der Kontaktkreis (größer als 0). Beispiel: 50 (22 → 33).
@export var percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.mine_talents.trigger_bonus_percent += percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.describe_trigger(percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("percent", percent)
