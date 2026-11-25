class_name FireDanceEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Feuertanz" (Talentbaum-Umbau, 25.11.2026):
## In Bewegung geschossen ist die Abklingzeit kürzer.

@export_group("Feuertanz")
## So viel kürzer, in Prozent (größer als 0, höchstens 100).
@export var cooldown_percent: float = 15.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.fire_dance = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_fire_dance(cooldown_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_percent_problems(cooldown_percent))
	return problems
