class_name SpiritWardEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Geisterwacht" (Rang 3, PRD Talentbäume der Zauber 7.3): Je lebendem Geist
## (auch ausgelösten) nimmt die Figur weniger Schaden, im selben Faktor wie Glaskern und Standhaft.
## Nur am Hauptzauber.

@export_group("Geisterwacht")
## So viel Prozent weniger Schaden je Geist (größer als 0, höchstens 100). Beispiel: 3.
@export var percent_per_spirit: float = 3.0
## Höchstens so viel Prozent zusammen (mindestens `percent_per_spirit`, höchstens 100). Beispiel:
## 15.
@export var max_percent: float = 15.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.ward_percent_per_spirit = maxf(talents.ward_percent_per_spirit, percent_per_spirit)
	talents.ward_max_percent = maxf(talents.ward_max_percent, max_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.describe_ward(percent_per_spirit, max_percent)


func validate() -> Array[String]:
	var problems := _find_percent_problems(percent_per_spirit)
	problems.append_array(_find_percent_problems(max_percent))
	if max_percent < percent_per_spirit:
		problems.append("max_percent darf nicht unter percent_per_spirit liegen.")
	return problems
