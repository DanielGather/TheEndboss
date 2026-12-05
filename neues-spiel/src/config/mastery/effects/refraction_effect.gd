class_name RefractionEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Brechung" (Rang 5, nach Prisma, PRD Talentbäume der Zauber 7.2): mehr
## Nebenstrahlen und eine höhere Grenze mit Streulicht.

@export_group("Brechung")
## So viele Nebenstrahlen statt der des Prismas (mindestens 1). Beispiel: 3.
@export var beam_count: int = 3
## Höchstens so viele mit denen der Rune Streulicht (mindestens `beam_count`). Beispiel: 5.
@export var max_beams: int = 5


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.prism_count = maxi(talents.prism_count, beam_count)
	talents.prism_max_beams = maxi(talents.prism_max_beams, max_beams)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_refraction(beam_count, max_beams)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if beam_count < 1 or max_beams < beam_count:
		problems.append(
			(
				"beam_count mindestens 1, max_beams mindestens beam_count (%d, %d)."
				% [beam_count, max_beams]
			)
		)
	return problems
