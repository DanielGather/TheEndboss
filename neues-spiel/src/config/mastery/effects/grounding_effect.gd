class_name GroundingEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Erdung" (Rang 2, PRD Talentbäume der Zauber 5): Der erste Einschlag (samt
## Gabeln) macht mehr Schaden, jeder Sprung verliert mehr. Mit der Rune Überspannung multiplizieren
## sich beide Faktoren (`ChainShape`).

@export_group("Erdung")
## Zuschlag auf den ersten Einschlag in Prozent (größer als 0). Beispiel: 25.
@export var first_hit_bonus_percent: float = 25.0
## So viel Prozent verliert jeder Sprung zusätzlich (größer als 0, höchstens 100). Beispiel: 10 =
## ein Sprung macht 90 % von dem, was er sonst machen würde.
@export var jump_loss_percent: float = 10.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.first_hit_bonus_percent = maxf(talents.first_hit_bonus_percent, first_hit_bonus_percent)
	talents.jump_loss_percent = maxf(talents.jump_loss_percent, jump_loss_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_grounding(
		first_hit_bonus_percent, jump_loss_percent
	)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems(
		"first_hit_bonus_percent", first_hit_bonus_percent
	)
	problems.append_array(_find_percent_problems(jump_loss_percent))
	return problems
