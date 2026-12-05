class_name BindingRuneEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Fesselrune" (Rang 3, PRD Talentbäume der Zauber 7.4): Gegner, die eine
## Explosion überleben, stehen kurz still (Elite kürzer). Der Dungeon hat keine Bosse, es gibt
## deshalb keine Ausnahme für sie.

@export_group("Fesselrune")
## So lange stehen Getroffene still, in Millisekunden (größer als 0). Beispiel: 1000.
@export var hold_ms: float = 1000.0
## So lange stehen getroffene Elite still, in Millisekunden (ab 0). Beispiel: 500.
@export var elite_hold_ms: float = 500.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.bind_hold_ms = maxf(talents.bind_hold_ms, hold_ms)
	talents.bind_elite_hold_ms = maxf(talents.bind_elite_hold_ms, elite_hold_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.describe_binding(hold_ms, elite_hold_ms)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("hold_ms", hold_ms)
	problems.append_array(ConfigChecks.find_non_negative_problems("elite_hold_ms", elite_hold_ms))
	return problems
