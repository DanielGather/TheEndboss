class_name PrismEffect
extends AbilityUpgradeEffect
## Glutstrahl-Form "Prisma" (Rang 4, PRD Talentbäume der Zauber 7.2): Nebenstrahlen auf die Gegner,
## die dem Ziel am nächsten sind (in Reichweite der Figur). Anders als Streulicht heizt jeder auf
## eigenem Ziel mit eigener Hitze auf; Nebentakte mit eigenem Krit-Wurf, die den Zustand des Strahls
## auflegen. Mit Streulicht zählen beide zusammen bis zu einer Grenze.

@export_group("Prisma")
## So viele Nebenstrahlen (mindestens 1). Beispiel: 2.
@export var beam_count: int = 2
## Schaden eines Nebenstrahls in Prozent eines Takts mit seiner Hitze (größer als 0, höchstens
## 100). Beispiel: 35.
@export var damage_percent: float = 35.0
## Höchstens so viele Nebenstrahlen mit denen der Rune Streulicht (mindestens `beam_count`).
## Beispiel: 4.
@export var max_beams: int = 4


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.form = EmberBeamTalents.Form.PRISM
	talents.prism_count = maxi(talents.prism_count, beam_count)
	talents.prism_damage_percent = maxf(talents.prism_damage_percent, damage_percent)
	talents.prism_max_beams = maxi(talents.prism_max_beams, max_beams)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_prism(beam_count, damage_percent, max_beams)


func validate() -> Array[String]:
	var problems := _find_percent_problems(damage_percent)
	if beam_count < 1 or max_beams < beam_count:
		problems.append(
			(
				"beam_count mindestens 1, max_beams mindestens beam_count (%d, %d)."
				% [beam_count, max_beams]
			)
		)
	return problems
