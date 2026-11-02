class_name InstantXpEffect
extends AbilityUpgradeEffect
## EXP als Ersatzkarte (PRD Fähigkeiten-Upgrades 4.5): Ist nichts anderes mehr ziehbar, gibt die
## Karte sofort EXP und damit das nächste Level-up näher.

@export_group("EXP")
## EXP, die die Wahl sofort gibt (mindestens 1). Beispiel: 50.
@export var amount: int = 50


func accumulate_into(_tally: AbilityEffectTally) -> void:
	pass


func get_instant_xp() -> int:
	return amount


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_instant_xp(amount)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if amount < 1:
		problems.append("amount muss mindestens 1 sein (ist %d)." % amount)
	return problems
