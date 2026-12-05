class_name EyeOfStormEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Auge des Sturms" (Rang 8, PRD Talentbäume der Zauber 5): Steht die Figur beim
## Einschlag still (dieselbe Regel wie Ruhepol und Sturmschritt: keine Bewegung seit dem letzten
## Bild), hat die Kette mehr Sprünge (Donnerkeil: mehr Einschläge; Wanderfunke: Sprünge nach dem
## Ende).

@export_group("Auge des Sturms")
## So viele Sprünge mehr im Stand (mindestens 1). Beispiel: 1.
@export var extra_jumps: int = 1


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.standing_extra_jumps = maxi(talents.standing_extra_jumps, extra_jumps)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_eye_of_storm(extra_jumps)


func validate() -> Array[String]:
	if extra_jumps < 1:
		return ["extra_jumps muss mindestens 1 sein."] as Array[String]
	return [] as Array[String]
