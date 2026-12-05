class_name GrazingEmberEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Streifglut" (Rang 3, nach Übersprung, PRD Talentbäume der Zauber 7.2): Gegner,
## die die Linie zwischen Figur und Ziel berühren, nehmen je Takt einen Teil eines Takts ohne Hitze
## als Nebentakt (kein Krit, legt den Zustand des Strahls auf), höchstens so viele je Takt.

@export_group("Streifglut")
## Breite der Linie in Einheiten (größer als 0). Beispiel: 24.
@export var width_px: float = 24.0
## Schaden je Takt in Prozent eines Takts ohne Hitze (größer als 0, höchstens 100). Beispiel: 30.
@export var damage_percent: float = 30.0
## Höchstens so viele Gegner je Takt (mindestens 1). Beispiel: 6.
@export var max_targets: int = 6


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.graze_width_px = maxf(talents.graze_width_px, width_px)
	talents.graze_damage_percent = maxf(talents.graze_damage_percent, damage_percent)
	talents.graze_max_targets = maxi(talents.graze_max_targets, max_targets)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.describe_grazing(width_px, damage_percent, max_targets)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("width_px", width_px)
	problems.append_array(_find_percent_problems(damage_percent))
	if max_targets < 1:
		problems.append("max_targets muss mindestens 1 sein (ist %d)." % max_targets)
	return problems
