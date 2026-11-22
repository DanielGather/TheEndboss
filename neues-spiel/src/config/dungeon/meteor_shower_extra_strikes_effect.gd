class_name MeteorShowerExtraStrikesEffect
extends AbilityUpgradeEffect
## Mehr Meteore (`meteorShowerExtraStrikes`, Teil der Meteorschauer-Stufen): `count` zusätzliche
## Meteore fallen jedes Mal mit, wenn ein neuer fällig ist. Stapel addieren sich.

@export_group("Meteore")
## Zusätzliche Meteore je Spawn-Zeitpunkt (mindestens 1). Referenzwert (count): 2.
@export var count: int = 0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_meteor_shower_extra_strikes(count)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_meteor_extra_strikes(count)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	return problems
