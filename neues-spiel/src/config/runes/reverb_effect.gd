class_name ReverbEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Widerhall (PRD Zauber, Auslöser, Runenwörter 5.4, Etappe 11): Ein Krit des
## Hauptzaubers trifft dasselbe Ziel noch einmal mit einem Anteil seines Schadens, höchstens so oft
## je Sekunde. Ein Widerhall löst nichts aus (keinen Widerhall, keinen Auslöser). Passt zu jedem
## Zauber. Mehrere zählen nicht doppelt: Es gelten der größte Anteil und die größte Obergrenze.

## Anteil des Krit-Treffers in Prozent, mit dem der Widerhall trifft (größer als 0). Beispiel: 40.
@export var damage_percent: float = 40.0
## Höchstens so viele Widerhalle je Sekunde (ab 1). Beispiel: 2.
@export var max_per_second: int = 2


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_reverb(damage_percent, max_per_second)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_reverb(damage_percent, max_per_second)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("damage_percent", damage_percent)
	if max_per_second < 1:
		problems.append("max_per_second muss mindestens 1 sein.")
	return problems


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln die Wirkung nicht.
func stacks_with_copies() -> bool:
	return false
