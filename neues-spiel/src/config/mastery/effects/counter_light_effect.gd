class_name CounterLightEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Gegenlicht" (Rang 5, nach Leuchtfeuer, PRD Talentbäume der Zauber 7.2):
## Weitere Strahlen kreisen, gleichmäßig verteilt (zwei: gegenüber).

@export_group("Gegenlicht")
## So viele kreisende Strahlen (mindestens 2). Beispiel: 2.
@export var beam_count: int = 2


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.beacon_beams = maxi(talents.beacon_beams, beam_count)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_counter_light(beam_count)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if beam_count < 2:
		problems.append("beam_count muss mindestens 2 sein (ist %d)." % beam_count)
	return problems
