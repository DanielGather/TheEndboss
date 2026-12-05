class_name SparkHeatEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Funkenhitze" (Rang 6, PRD Talentbäume der Zauber 7.2): Jeder kritische Takt
## am Ziel bringt sofort eine Stufe Hitze; Nebenstrahlen und Kegel nicht.

@export_group("Funkenhitze")
## Höchstens so viele Stufen je Sekunde (mindestens 1). Beispiel: 2.
@export var max_per_s: int = 2


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.spark_heat_per_s = maxi(talents.spark_heat_per_s, max_per_s)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_spark_heat(max_per_s)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if max_per_s < 1:
		problems.append("max_per_s muss mindestens 1 sein (ist %d)." % max_per_s)
	return problems
