class_name DeathSparkEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Todesfunke (PRD Zauber, Auslöser, Runenwörter 5.4, Etappe 11): Ein Kill des
## Hauptzaubers löst am Ort des Todes eine Nova aus, ein Anteil eines Treffers an allen Gegnern im
## Umkreis, höchstens so oft je Sekunde. Eine Nova löst nichts aus (keine Nova, keinen Auslöser).
## Passt zu jedem Zauber. Mehrere zählen nicht doppelt: Es gelten die stärksten Werte.

## Schaden der Nova in Prozent eines Treffers des Zaubers (größer als 0). Beispiel: 50.
@export var damage_percent: float = 50.0
## Umkreis der Nova (größer als 0). Beispiel: 80.
@export var radius_px: float = 80.0
## Höchstens so viele Novas je Sekunde (ab 1). Beispiel: 4.
@export var max_per_second: int = 4


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_death_spark(damage_percent, radius_px, max_per_second)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_death_spark(damage_percent, radius_px, max_per_second)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("damage_percent", damage_percent)
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	if max_per_second < 1:
		problems.append("max_per_second muss mindestens 1 sein.")
	return problems


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln die Wirkung nicht.
func stacks_with_copies() -> bool:
	return false
