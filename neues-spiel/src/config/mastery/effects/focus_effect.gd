class_name FocusEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Brennpunkt" (Talentbaum-Umbau, 25.11.2026):
## Jeder weitere Treffer auf denselben Gegner macht mehr Schaden, je Gegner gezählt.

@export_group("Brennpunkt")
## Mehr Schaden je Treffer davor, in Prozent (größer als 0, höchstens 100).
@export var percent_per_hit: float = 8.0
## Höchster Zuschlag in Prozent (größer als 0, höchstens 100).
@export var max_percent: float = 40.0
## Ohne Treffer verfällt er nach so vielen Millisekunden (größer als 0).
@export var reset_ms: float = 2000.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.focus = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_focus(percent_per_hit, max_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_percent_problems(percent_per_hit))
	problems.append_array(_find_percent_problems(max_percent))
	problems.append_array(ConfigChecks.find_positive_problems("reset_ms", reset_ms))
	return problems
