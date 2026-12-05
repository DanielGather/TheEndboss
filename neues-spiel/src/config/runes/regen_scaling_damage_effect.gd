class_name RegenScalingDamageEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Lebensquell (PRD Kettenblitz/Pulsschlag 6, Etappe 9): Die Regeneration je
## Sekunde zählt (anteilig) als Angriffsschaden, jeder Treffer nimmt sie mit seinem Schadensfaktor
## mit (PRD 4.3); dafür heilt die Regeneration nur noch zum Teil (im Dungeon und im Boss-Kampf).
## Mehrere zählen nicht doppelt: Es gilt der größte Anteil und die kleinste Heilung.

## So viel Prozent der Regeneration je Sekunde zählen als Angriffsschaden (über 0). Beispiel: 150.
@export var regen_percent: float = 100.0
## Faktor auf die Heilung der Regeneration (0 bis 1, 0,5 = halb). Beispiel: 0,5.
@export_range(0.0, 1.0, 0.05) var regen_heal_factor: float = 0.5


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_regen_damage(regen_percent, regen_heal_factor)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_regen_damage(regen_percent, regen_heal_factor)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("regen_percent", regen_percent)
	problems.append_array(
		ConfigChecks.find_range_problems("regen_heal_factor", regen_heal_factor, 0.0, 1.0)
	)
	return problems


## Wirkt nur mit einer Fläche (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.AREA


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln weder Wirkung noch Preis.
func stacks_with_copies() -> bool:
	return false
