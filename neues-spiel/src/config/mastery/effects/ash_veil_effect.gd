class_name AshVeilEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Ascheschleier" (Talentbaum-Umbau, 25.11.2026):
## Versengte Gegner machen weniger Schaden (Schläge, Pfeile und Strahl).

@export_group("Ascheschleier")
## So viel weniger Schaden machen versengte Gegner, in Prozent (größer als 0, höchstens 100).
@export var damage_reduction_percent: float = 10.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.ash_veil = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_ash_veil(damage_reduction_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_percent_problems(damage_reduction_percent))
	return problems
