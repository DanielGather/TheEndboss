class_name SeekingEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Zielsuche (PRD Kettenblitz/Pulsschlag 6, Etappe 7): Geschosse lenken im Flug
## zum nächsten Ziel vor ihnen (höchstens `turn_deg_per_s` Grad je Sekunde); dafür fliegen sie
## langsamer. Im Boss-Kampf lenken sie nie zur Käfigwand und nie zu Siegeln oder Kristallen des
## Archivars (`ProjectileCourse`). Mehrere zählen nicht doppelt: Es gilt die stärkste Lenkung, die
## Abzüge vom Tempo multiplizieren sich.

## Wie weit ein Geschoss je Sekunde zum Ziel dreht, in Grad (über 0). Beispiel: 90.
@export var turn_deg_per_s: float = 60.0
## Abzug vom Geschosstempo in Prozent (0 bis unter 100). Beispiel: 20.
@export var speed_price_percent: float = 25.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_seeking(turn_deg_per_s)
	tally.add_projectile_speed_factor(1.0 - speed_price_percent / 100.0)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_seeking(turn_deg_per_s, speed_price_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("turn_deg_per_s", turn_deg_per_s)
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
	var free := duplicate() as SeekingEffect
	free.speed_price_percent = 0.0
	return free


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln weder Wirkung noch Preis.
func stacks_with_copies() -> bool:
	return false
