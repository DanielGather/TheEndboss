class_name StormRunEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Sturmlauf" (Rang 8, PRD Talentbäume der Zauber 5): Nach einem Blink ist der
## nächste Wurf sofort bereit (die Abklingzeit endet). Nur beim Kettenblitz als Start-Zauber; der
## gebundene wirft ohnehin nur auf Auslöser.


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.chain_talents.ready_after_blink = true


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.storm_run_text


func validate() -> Array[String]:
	return [] as Array[String]
