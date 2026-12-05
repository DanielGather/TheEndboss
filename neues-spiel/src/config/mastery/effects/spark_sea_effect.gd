class_name SparkSeaEffect
extends AbilityUpgradeEffect
## Meisterkarte "Funkenmeer" des Geisterschwarms (PRD Talentbäume der Zauber 7.3): Erlischt ein
## Geist, zerfällt er in Funken, die je einen Stoß auf die nächsten Gegner machen. Stufe 2: Der
## Schwarm darf mehr Geister rufen.

@export_group("Funkenmeer")
## So viele Funken je erlöschendem Geist (mindestens 1). Beispiel: 2.
@export var spark_count: int = 2
## Schaden eines Funkens in Prozent eines Stoßes (größer als 0, höchstens 100). Beispiel: 50.
@export var damage_percent: float = 50.0
## Stufe 2: so viele gerufene Geister je eigenem (0 = wie der Schwarm). Beispiel: 3.
@export var swarm_per_spirit: int = 0
## Stufe 2: höchstens so viele Geister zusammen (0 = wie der Schwarm). Beispiel: 16.
@export var swarm_max_total: int = 0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.spark_count = maxi(talents.spark_count, spark_count)
	talents.spark_damage_percent = maxf(talents.spark_damage_percent, damage_percent)
	talents.swarm_per_spirit = maxi(talents.swarm_per_spirit, swarm_per_spirit)
	talents.swarm_max_total = maxi(talents.swarm_max_total, swarm_max_total)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_sparks(
		spark_count, damage_percent, swarm_per_spirit, swarm_max_total
	)


func validate() -> Array[String]:
	var problems := _find_percent_problems(damage_percent)
	if spark_count < 1 or swarm_per_spirit < 0 or swarm_max_total < 0:
		problems.append("spark_count mindestens 1, Schwarm-Werte ab 0.")
	return problems
