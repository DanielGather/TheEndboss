class_name LeapingMineEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Springmine" (Rang 4, Form, PRD Talentbäume der Zauber 7.4): Scharfe Minen
## springen den nächsten Gegner im Umkreis an und explodieren bei Berührung; ohne Gegner in
## Reichweite bleiben sie liegen.

@export_group("Springmine")
## Umkreis um die Mine, in dem sie einen Gegner anspringt (größer als 0). Beispiel: 160.
@export var radius_px: float = 160.0
## Tempo des Sprungs in Einheiten je Sekunde (größer als 0). Beispiel: 300.
@export var speed_px: float = 300.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.form = RuneMineTalents.Form.LEAPING
	talents.leap_radius_px = maxf(talents.leap_radius_px, radius_px)
	talents.leap_speed_px = maxf(talents.leap_speed_px, speed_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_leaping(radius_px, speed_px)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(ConfigChecks.find_positive_problems("speed_px", speed_px))
	return problems
