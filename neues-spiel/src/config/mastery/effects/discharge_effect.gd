class_name DischargeEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Entladung" (Rang 3 nach Statik, PRD Talentbäume der Zauber 5): Ist die Statik
## voll geladen, trifft der erste Einschlag des Wurfs sicher kritisch; die Sprünge würfeln weiter
## selbst. Ohne Statik wirkt es nicht, mit einer Rune ohne Krits (Kalte Präzision) auch nicht.


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.chain_talents.discharges = true


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.discharge_text


func validate() -> Array[String]:
	return [] as Array[String]
