class_name SpiritLeapEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Geistersprung" (Rang 8, PRD Talentbäume der Zauber 7.3): Nach einem Blink
## kommt der nächste Angriffstakt sofort; die Geister stoßen auf die Gegner am Zielpunkt. Nur am
## Hauptzauber.


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.spirit_talents.leaps_after_blink = true


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.leap_text


func validate() -> Array[String]:
	return [] as Array[String]
