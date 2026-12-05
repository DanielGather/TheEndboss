class_name HuntOnEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Weiterjagen" (Rang 3, PRD Talentbäume der Zauber 7.3): Tötet ein Stoß sein
## Ziel, stößt der Geist sofort (im nächsten Bild) auf den nächsten Gegner um den Toten noch einmal;
## einmal je Kill, dieser Stoß löst kein weiteres Weiterjagen aus.

@export_group("Weiterjagen")
## Umkreis um den Toten, in dem der nächste Gegner gesucht wird (größer als 0). Beispiel: 120.
@export var radius_px: float = 120.0
## Schaden des zweiten Stoßes in Prozent eines Stoßes (größer als 0, höchstens 100). Beispiel: 50.
@export var damage_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.chase_radius_px = maxf(talents.chase_radius_px, radius_px)
	talents.chase_damage_percent = maxf(talents.chase_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.describe_chase(radius_px, damage_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(_find_percent_problems(damage_percent))
	return problems
