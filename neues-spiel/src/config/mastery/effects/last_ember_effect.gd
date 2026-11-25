class_name LastEmberEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Letzte Glut" (Talentbaum-Umbau, 25.11.2026):
## Mit wenig Leben machen die Feuerbälle mehr Schaden und lösen mehr Lebensraub aus.

@export_group("Letzte Glut")
## Unter so viel Prozent des Lebens (größer als 0, höchstens 100).
@export var hp_percent: float = 35.0
## Mehr Schaden in Prozent (größer als 0, höchstens 100).
@export var damage_percent: float = 40.0
## Mehr Lebensraub der Feuerbälle in Prozent (größer als 0, höchstens 100).
@export var lifesteal_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.last_ember = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_last_ember(hp_percent, damage_percent, lifesteal_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_percent_problems(hp_percent))
	problems.append_array(_find_percent_problems(damage_percent))
	problems.append_array(_find_percent_problems(lifesteal_percent))
	return problems
