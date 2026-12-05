class_name ProjectilePullEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Sog (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 4): Das Geschoss zieht
## Gegner im Umkreis in seine Bahn; dafür fliegt es langsamer. Im Boss-Kampf stehen Boss und Diener
## fest: Das Geschoss trifft sie dort, wenn sie höchstens um den Umkreis neben seiner Bahn liegen
## (`ProjectileCourse`). Mehrere zählen nicht doppelt: Es gelten der größte Umkreis und der
## stärkste Zug, die Abzüge vom Tempo multiplizieren sich.

## Umkreis um das Geschoss, aus dem es Gegner in seine Bahn zieht (größer als 0). Beispiel: 60.
@export var radius_px: float = 60.0
## So schnell zieht es sie zur Bahn, in Einheiten je Sekunde (größer als 0). Beispiel: 700.
@export var pull_speed_px_per_s: float = 700.0
## Abzug vom Geschosstempo in Prozent (0 bis unter 100). Beispiel: 15.
@export var speed_price_percent: float = 15.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_projectile_pull(radius_px, pull_speed_px_per_s)
	tally.add_projectile_speed_factor(1.0 - speed_price_percent / 100.0)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_projectile_pull(radius_px, speed_price_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(
		ConfigChecks.find_positive_problems("pull_speed_px_per_s", pull_speed_px_per_s)
	)
	if speed_price_percent < 0.0 or speed_price_percent >= 100.0:
		problems.append(
			"speed_price_percent muss von 0 bis unter 100 liegen (ist %s)." % speed_price_percent
		)
	return problems


## Wirkt nur mit Geschossen (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.PROJECTILE


## Ohne den Abzug vom Geschosstempo (Entfesselt).
func without_price() -> AbilityUpgradeEffect:
	var free := duplicate() as ProjectilePullEffect
	free.speed_price_percent = 0.0
	return free


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln weder Wirkung noch Preis.
func stacks_with_copies() -> bool:
	return false
