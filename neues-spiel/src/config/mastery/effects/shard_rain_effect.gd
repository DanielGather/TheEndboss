class_name ShardRainEffect
extends AbilityUpgradeEffect
## Meisterkarte "Splitterregen" (Rang 5 nach Splitterglut, PRD Feuerball-Talentbaum 5, neu): Ein
## Splitter zerfällt bei seinem Treffer noch einmal in kleinere Splitter (mit den Werten der
## Splitterglut). Jede Stufe hat ihren eigenen Effekt; es gilt die höchste Zahl.

@export_group("Splitterregen")
## In wie viele Splitter ein Splitter noch einmal zerfällt (mindestens 1). Beispiel: 2.
@export var count: int = 2


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.shard_resplit_count = maxi(
		tally.fireball_talents.shard_resplit_count, count
	)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_shard_rain(count)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	return problems
