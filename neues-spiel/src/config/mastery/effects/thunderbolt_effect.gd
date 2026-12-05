class_name ThunderboltEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Donnerkeil" (Rang 4, Form, PRD Talentbäume der Zauber 5): Der Blitz springt
## nicht mehr. Jeder Sprung, den er hätte (Config, Verzweigung, Auge des Sturms), schlägt mit einem
## Anteil des ersten Einschlags noch einmal im ersten Ziel ein, jeder mit eigenem Krit-Wurf.

@export_group("Donnerkeil")
## Schaden jedes weiteren Einschlags in Prozent des ersten (größer als 0). Beispiel: 50.
@export var strike_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.form = ChainLightningTalents.Form.THUNDERBOLT
	talents.thunderbolt_percent = maxf(talents.thunderbolt_percent, strike_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_thunderbolt(strike_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("strike_percent", strike_percent)
