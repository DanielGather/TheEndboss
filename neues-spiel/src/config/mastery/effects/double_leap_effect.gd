class_name DoubleLeapEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Doppelsprung" (Rang 5, Vertiefung der Springmine, PRD Talentbäume der Zauber
## 7.4): Nach der Explosion springt die Mine noch einmal zum nächsten Gegner im Umkreis (nicht zu
## dem, der sie gezündet hat) und explodiert dort mit weniger Schaden; einmal je Mine.

@export_group("Doppelsprung")
## Umkreis um die Explosion, in dem der nächste Gegner gesucht wird (größer als 0). Beispiel: 160.
@export var radius_px: float = 160.0
## Schaden der zweiten Explosion in Prozent (größer als 0, höchstens 100). Beispiel: 60.
@export var damage_percent: float = 60.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.double_leap_radius_px = maxf(talents.double_leap_radius_px, radius_px)
	talents.double_leap_damage_percent = maxf(talents.double_leap_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_double_leap(damage_percent, radius_px)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(_find_percent_problems(damage_percent))
	return problems
