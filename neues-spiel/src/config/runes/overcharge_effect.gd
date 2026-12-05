class_name OverchargeEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Überladung (PRD Zauber, Auslöser, Runenwörter 5.4, Etappe 11): Jeder n-te
## Wurf des Hauptzaubers macht ein Vielfaches seines Schadens und seine Flächen sind größer (was ein
## Wurf ist, sagt PRD 4.5: beim Glutstrahl jede Sekunde, bei den Glutgeistern ein Angriffstakt).
## Passt zu jedem Zauber. Mehrere zählen nicht doppelt: Es gelten der kürzeste Abstand und die
## stärksten Werte.

## Jeder wievielte Wurf ist überladen (ab 2). Beispiel: 10.
@export var every_nth_cast: int = 10
## Schaden des überladenen Wurfs in Prozent (über 100; 250 = das 2,5-Fache). Beispiel: 250.
@export var damage_percent: float = 250.0
## Faktor auf die Flächen des überladenen Wurfs (ab 1; 2 = doppelt so groß). Beispiel: 2.
@export var size_factor: float = 2.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_overcharge(every_nth_cast, damage_percent, size_factor)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_overcharge(every_nth_cast, damage_percent, size_factor)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if every_nth_cast < 2:
		problems.append("every_nth_cast muss mindestens 2 sein.")
	if damage_percent <= 100.0:
		problems.append("damage_percent muss über 100 liegen.")
	if size_factor < 1.0:
		problems.append("size_factor muss mindestens 1 sein.")
	return problems


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln die Wirkung nicht.
func stacks_with_copies() -> bool:
	return false
