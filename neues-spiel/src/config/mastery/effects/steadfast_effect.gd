class_name SteadfastEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Standhaft" (Rang 8, PRD Talentbäume der Zauber 6): Je Gegner im Radius des
## Pulses (der Kreis ohne Form und ohne Taktgefühl) nimmt die Figur weniger Schaden, höchstens bis
## zur Obergrenze. Nur am Pulsschlag als Hauptzauber (`DungeonSpellcaster`).

@export_group("Standhaft")
## Weniger Schaden je Gegner im Radius in Prozent (größer als 0). Beispiel: 2.
@export var percent_per_enemy: float = 2.0
## Höchstens so viel weniger Schaden in Prozent (größer als 0, höchstens 100). Beispiel: 20.
@export var max_percent: float = 20.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.guard_percent_per_enemy = maxf(talents.guard_percent_per_enemy, percent_per_enemy)
	talents.guard_max_percent = maxf(talents.guard_max_percent, max_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_steadfast(percent_per_enemy, max_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("percent_per_enemy", percent_per_enemy)
	problems.append_array(_find_percent_problems(max_percent))
	return problems
