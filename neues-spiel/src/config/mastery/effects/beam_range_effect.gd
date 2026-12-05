class_name BeamRangeEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Fernglut" (Rang 1, PRD Talentbäume der Zauber 7.2): Der Strahl reicht weiter;
## mit dem Abzug der Bündelung multipliziert.

@export_group("Fernglut")
## Zuschlag auf die Reichweite in Prozent (größer als 0). Beispiel: 15 (380 → 437).
@export var range_percent: float = 15.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.beam_talents.range_bonus_percent += range_percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.describe_range(range_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("range_percent", range_percent)
