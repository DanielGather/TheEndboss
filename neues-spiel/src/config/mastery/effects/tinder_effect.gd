class_name TinderEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Zunder": Versengen stapelt. Jeder weitere Treffer auf einen versengten Gegner
## legt einen Stapel drauf, aber nur alle `interval_ms` einen (bei vielen Feuerbällen wären sonst
## alle Stapel sofort voll). Läuft das Versengen ab, sind die Stapel weg.

@export_group("Zunder")
## Höchstzahl der Stapel (größer als 0). Beispiel: 3.
@export var max_stacks: int = 3
## Wie viel mehr Schaden der Gegner je Stapel nimmt, in Prozent (größer als 0). Beispiel: 5.
@export var percent_per_stack: float = 5.0
## Frühestens so lange nach dem letzten Stapel kommt der nächste, in Millisekunden (größer als 0).
@export var interval_ms: float = 500.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.tinder = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_tinder(max_stacks, percent_per_stack, interval_ms)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("max_stacks", max_stacks))
	problems.append_array(_find_percent_problems(percent_per_stack))
	problems.append_array(ConfigChecks.find_positive_problems("interval_ms", interval_ms))
	return problems
