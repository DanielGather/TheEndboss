class_name StarFanEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Sternfächer" (Rang 5, nach Eisspeer-Fächer, PRD Talentbäume der Zauber 7.1):
## mehr Lanzen im Fächer und eine höhere Obergrenze je Wurf.

@export_group("Sternfächer")
## Lanzen je Fächer (mindestens 2; es gilt die größere Zahl). Beispiel: 5.
@export var lance_count: int = 5
## Höchstens so viele Lanzen je Wurf (mindestens so viele wie ein Fächer). Beispiel: 25.
@export var max_lances: int = 25


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.fan_count = maxi(talents.fan_count, lance_count)
	talents.fan_max_lances = maxi(talents.fan_max_lances, max_lances)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_star_fan(lance_count, max_lances)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if lance_count < 2:
		problems.append("lance_count muss mindestens 2 sein (ist %d)." % lance_count)
	if max_lances < lance_count:
		problems.append("max_lances muss mindestens lance_count sein (ist %d)." % max_lances)
	return problems
