class_name ConductiveEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Leitfähig" (Rang 2, PRD Talentbäume der Zauber 5): Ein Sprung auf einen
## geschockten Gegner verliert keinen Schaden. Geschockt zählt, wer es vor dem Wurf war (der Schock
## eines Treffers wirkt erst nach seinem Schaden). Ist der normale Sprung stärker (Überspannung),
## gilt er.

@export_group("Leitfähig")
## Schaden eines Sprungs auf einen geschockten Gegner in Prozent des vorigen Treffers (größer als
## 0). Beispiel: 100 = kein Verlust.
@export var shocked_jump_percent: float = 100.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.chain_talents.shocked_jump_percent = maxf(
		tally.chain_talents.shocked_jump_percent, shocked_jump_percent
	)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_conductive(shocked_jump_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("shocked_jump_percent", shocked_jump_percent)
