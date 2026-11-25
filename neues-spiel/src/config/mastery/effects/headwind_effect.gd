class_name HeadwindEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Gegenwind" (Talentbaum-Umbau, 25.11.2026):
## Weggestoßene Gegner sind eine Zeit lang langsamer.

@export_group("Gegenwind")
## So viel langsamer, in Prozent (größer als 0, höchstens 100).
@export var slow_percent: float = 30.0
## So lange, in Millisekunden (größer als 0).
@export var duration_ms: float = 1500.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.headwind = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_headwind(slow_percent, duration_ms)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_percent_problems(slow_percent))
	problems.append_array(ConfigChecks.find_positive_problems("duration_ms", duration_ms))
	return problems
