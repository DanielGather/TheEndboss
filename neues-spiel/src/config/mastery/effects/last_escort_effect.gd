class_name LastEscortEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Letztes Geleit" (Rang 8, PRD Talentbäume der Zauber 7.3): Unter einer
## Schwelle des Lebens heilt jeder Stoß die Figur, gedeckelt je Takt. Nur am Hauptzauber.

@export_group("Letztes Geleit")
## Unter so viel Prozent Leben wirkt es (größer als 0, höchstens 100). Beispiel: 35.
@export var life_percent: float = 35.0
## Heilung je Stoß in Prozent des Lebens (größer als 0, höchstens 100). Beispiel: 0,5.
@export var heal_percent: float = 0.5
## Höchstens so viel Heilung je Takt in Prozent (mindestens `heal_percent`, höchstens 100).
## Beispiel: 3.
@export var max_heal_percent: float = 3.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.escort_life_percent = maxf(talents.escort_life_percent, life_percent)
	talents.escort_heal_percent = maxf(talents.escort_heal_percent, heal_percent)
	talents.escort_max_heal_percent = maxf(talents.escort_max_heal_percent, max_heal_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_escort(
		life_percent, heal_percent, max_heal_percent
	)


func validate() -> Array[String]:
	var problems := _find_percent_problems(life_percent)
	problems.append_array(_find_percent_problems(heal_percent))
	problems.append_array(_find_percent_problems(max_heal_percent))
	if max_heal_percent < heal_percent:
		problems.append("max_heal_percent darf nicht unter heal_percent liegen.")
	return problems
