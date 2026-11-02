class_name SparkSoulsEffect
extends AbilityUpgradeEffect
## Eine Stufe von "Funkenseelen" (PRD Fähigkeiten-Upgrades 7.1): Wie viele Funken ein Orb schießt
## und wie viele Gegner sie durchschlagen. Die Stufen stehen als Effekte der Option (Stufe 1 in
## `effect`, die weiteren in `later_stack_effects`); die gemeinsamen Werte in `params`. Die höchste
## gewählte Stufe gilt, die Werte ersetzen die der vorigen.

@export_group("Stufe")
## Funken je eingesammeltem EXP-Orb (mindestens 1). Beispiel: 2.
@export var sparks_per_orb: int = 1
## Wie viele weitere Gegner ein Funke durchschlägt (mindestens 0). Beispiel: 1.
@export var pierce: int = 0

@export_group("Gemeinsame Werte")
## Schaden, Flug und Optik der Funken.
@export var params: SparkSoulsParams


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_spark_souls(params, sparks_per_orb, pierce)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_spark_souls(sparks_per_orb, pierce)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if sparks_per_orb < 1:
		problems.append("sparks_per_orb muss mindestens 1 sein (ist %d)." % sparks_per_orb)
	if pierce < 0:
		problems.append("pierce darf nicht negativ sein (ist %d)." % pierce)
	if params == null:
		problems.append("params fehlt.")
	else:
		for params_problem in params.validate():
			problems.append("params: %s" % params_problem)
	return problems
