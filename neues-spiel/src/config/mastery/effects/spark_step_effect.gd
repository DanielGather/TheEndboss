class_name SparkStepEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Funkenschritt" (Rang 8, PRD Talentbäume der Zauber 7.2): Nach einem Blink
## beginnt der Strahl am nächsten Ziel mit voller Hitze (einmal je Blink). Nur am Hauptzauber. Kein
## Zahlenwert: Die volle Hitze steht in der Config des Glutstrahls.


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.beam_talents.heats_after_blink = true


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.spark_step_text


func validate() -> Array[String]:
	return [] as Array[String]
