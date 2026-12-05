class_name HeatSourceEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Wärmequelle" (Rang 8, PRD Talentbäume der Zauber 7.2): Jede volle Sekunde
## auf demselben Ziel heilt die Figur, bei voller Hitze mehr; mit Leuchtfeuer je Sekunde mit
## mindestens einem Treffer. Nur am Hauptzauber.

@export_group("Wärmequelle")
## Heilung in Prozent des Lebens je Sekunde (größer als 0, höchstens 100). Beispiel: 0,5.
@export var heal_percent: float = 0.5
## Heilung bei voller Hitze (mindestens `heal_percent`, höchstens 100). Beispiel: 1.
@export var full_heat_heal_percent: float = 1.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.heal_percent = maxf(talents.heal_percent, heal_percent)
	talents.full_heat_heal_percent = maxf(talents.full_heat_heal_percent, full_heat_heal_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_heat_source(heal_percent, full_heat_heal_percent)


func validate() -> Array[String]:
	var problems := _find_percent_problems(heal_percent)
	problems.append_array(_find_percent_problems(full_heat_heal_percent))
	if full_heat_heal_percent < heal_percent:
		problems.append("full_heat_heal_percent darf nicht unter heal_percent liegen.")
	return problems
