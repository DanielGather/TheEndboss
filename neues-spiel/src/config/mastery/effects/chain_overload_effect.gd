class_name ChainOverloadEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Überlast" (Rang 6, Ersatz aus Etappe 0, PRD Talentbäume der Zauber 5): Trifft
## ein Wurf höchstens so viele verschiedene Gegner, macht jeder seiner Treffer mehr Schaden (das
## Gegenstück zur Meisterschaft Gedränge).

@export_group("Überlast")
## Zuschlag auf jeden Treffer des Wurfs in Prozent (größer als 0). Beispiel: 20.
@export var damage_percent: float = 20.0
## Der Wurf darf höchstens so viele verschiedene Gegner treffen (mindestens 1). Beispiel: 2.
@export var max_targets: int = 2


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.overload_percent = maxf(talents.overload_percent, damage_percent)
	talents.overload_max_targets = maxi(talents.overload_max_targets, max_targets)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_overload(damage_percent, max_targets)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("damage_percent", damage_percent)
	if max_targets < 1:
		problems.append("max_targets muss mindestens 1 sein.")
	return problems
