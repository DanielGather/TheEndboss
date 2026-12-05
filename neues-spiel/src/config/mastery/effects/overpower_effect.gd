class_name OverpowerEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Übermacht" (Rang 5, Vertiefung des Geisterschwarms, PRD Talentbäume der
## Zauber 7.3): Ein Stoß auf einen Gegner, den in diesem Takt schon andere Geister getroffen haben,
## macht mehr je Treffer davor; verfällt mit dem Takt.

@export_group("Übermacht")
## So viel Prozent mehr je Treffer davor (größer als 0, höchstens 100). Beispiel: 15.
@export var percent_per_hit: float = 15.0
## Höchstens so viel Prozent mehr (mindestens `percent_per_hit`, höchstens 100). Beispiel: 60.
@export var max_percent: float = 60.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.overpower_percent = maxf(talents.overpower_percent, percent_per_hit)
	talents.overpower_max_percent = maxf(talents.overpower_max_percent, max_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_overpower(percent_per_hit, max_percent)


func validate() -> Array[String]:
	var problems := _find_percent_problems(percent_per_hit)
	problems.append_array(_find_percent_problems(max_percent))
	if max_percent < percent_per_hit:
		problems.append("max_percent darf nicht unter percent_per_hit liegen.")
	return problems
