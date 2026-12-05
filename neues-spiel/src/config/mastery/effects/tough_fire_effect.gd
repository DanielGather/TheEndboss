class_name ToughFireEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Zähes Feuer" (Rang 6, PRD Talentbäume der Zauber 6): Jeder Gegner, den ein
## Puls trifft, heilt die Figur um einen Anteil ihres Lebens, höchstens bis zur Obergrenze je Puls.
## Nur am Pulsschlag als Hauptzauber (`DungeonSpellcaster`).

@export_group("Zähes Feuer")
## Heilung je getroffenem Gegner in Prozent des Lebens (größer als 0). Beispiel: 0,2.
@export var heal_percent_per_enemy: float = 0.2
## Höchstens so viel Heilung je Puls in Prozent des Lebens (größer als 0). Beispiel: 2.
@export var max_heal_percent: float = 2.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.heal_percent_per_enemy = maxf(talents.heal_percent_per_enemy, heal_percent_per_enemy)
	talents.heal_max_percent = maxf(talents.heal_max_percent, max_heal_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_tough_fire(heal_percent_per_enemy, max_heal_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems(
		"heal_percent_per_enemy", heal_percent_per_enemy
	)
	problems.append_array(ConfigChecks.find_positive_problems("max_heal_percent", max_heal_percent))
	return problems
