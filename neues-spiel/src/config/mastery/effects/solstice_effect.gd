class_name SolsticeEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Sonnenwende" (Talentbaum-Umbau, 25.11.2026):
## Der Feuerball wächst im Flug: größer und mehr Schaden, je weiter er geflogen ist.

@export_group("Sonnenwende")
## Höchster Zuschlag auf die Größe in Prozent (größer als 0, höchstens 100).
@export var max_size_percent: float = 30.0
## Höchster Zuschlag auf den Schaden in Prozent (größer als 0, höchstens 100).
@export var max_damage_percent: float = 30.0
## Nach so vielen Einheiten Flug sind beide voll (größer als 0).
@export var full_distance_px: float = 400.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.solstice = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_solstice(max_size_percent, max_damage_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_percent_problems(max_size_percent))
	problems.append_array(_find_percent_problems(max_damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("full_distance_px", full_distance_px))
	return problems
