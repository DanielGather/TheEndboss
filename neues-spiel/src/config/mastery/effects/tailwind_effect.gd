class_name TailwindEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Rückenwind" (Talentbaum-Umbau, 25.11.2026):
## Auf dem Rückweg (Bumerang) ist der Feuerball schneller und trifft härter, je weiter er
## zurückfliegt.

@export_group("Rückenwind")
## So viel schneller auf dem Rückweg, in Prozent (größer als 0, höchstens 100).
@export var speed_percent: float = 30.0
## Höchster Zuschlag auf den Schaden in Prozent (größer als 0, höchstens 100).
@export var max_damage_percent: float = 30.0
## Nach so vielen Einheiten Rückweg ist er voll (größer als 0).
@export var full_distance_px: float = 400.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.tailwind = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_tailwind(speed_percent, max_damage_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_percent_problems(speed_percent))
	problems.append_array(_find_percent_problems(max_damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("full_distance_px", full_distance_px))
	return problems
