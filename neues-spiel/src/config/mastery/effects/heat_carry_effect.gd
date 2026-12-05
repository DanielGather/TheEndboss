class_name HeatCarryEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Übersprung" (Rang 2, PRD Talentbäume der Zauber 7.2): Wechselt der Strahl das
## Ziel (auch weil es stirbt), behält er einen Teil seiner Hitze. Geht er aus, beginnt er bei 0.

@export_group("Übersprung")
## So viel Prozent seiner Hitze behält er (größer als 0, höchstens 100). Beispiel: 50.
@export var keep_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.switch_keep_percent = maxf(talents.switch_keep_percent, keep_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.describe_heat_carry(keep_percent)


func validate() -> Array[String]:
	return _find_percent_problems(keep_percent)
