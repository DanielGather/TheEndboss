class_name SteadyHandEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Ruhige Hand": Wer eine Weile still steht, dessen Feuerbälle machen mehr
## Schaden, bis er sich wieder bewegt. Es zählt der Moment des Abschusses.

@export_group("Ruhige Hand")
## So lange muss die Figur stehen, in Millisekunden (größer als 0). Beispiel: 500 = 0,5 s.
@export var still_ms: float = 500.0
## Zuschlag auf den Schaden in Prozent (größer als 0). Beispiel: 20.
@export var damage_percent: float = 20.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.steady_hand = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_steady_hand(still_ms, damage_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("still_ms", still_ms))
	problems.append_array(_find_percent_problems(damage_percent))
	return problems
