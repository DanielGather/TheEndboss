class_name WildfireEffect
extends AbilityUpgradeEffect
## Meisterkarte "Flächenbrand" (Rang 5 nach Glutsamen, PRD Feuerball-Talentbaum 5, neu): Die
## Feuerpfützen sind größer; auf Stufe 2 verschmelzen Pfützen, die sich berühren, und brennen
## länger (`EmberPuddleField`). Jede Stufe hat ihren eigenen Effekt; es gilt der der höchsten.

@export_group("Flächenbrand")
## Größerer Radius der Pfützen in Prozent (größer als 0). Beispiel: 50.
@export var radius_bonus_percent: float = 50.0
## Verschmelzen Pfützen, die sich berühren?
@export var merges: bool = false
## So viel länger brennt eine verschmolzene Pfütze als eine neue, in Millisekunden (mindestens 0).
## Beispiel: 1000 = 1 s.
@export var merge_extra_ms: float = 1000.0
## Größter Radius einer verschmolzenen Pfütze als Vielfaches des Grundradius (mindestens 1).
## Beispiel: 3.
@export var max_radius_multiplier: float = 3.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.set_wildfire(
		radius_bonus_percent, merges, merge_extra_ms, max_radius_multiplier
	)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_wildfire(radius_bonus_percent, merges, merge_extra_ms)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_positive_problems("radius_bonus_percent", radius_bonus_percent)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("merge_extra_ms", merge_extra_ms))
	if not is_finite(max_radius_multiplier) or max_radius_multiplier < 1.0:
		problems.append(
			"max_radius_multiplier muss mindestens 1 sein (ist %s)." % max_radius_multiplier
		)
	return problems
