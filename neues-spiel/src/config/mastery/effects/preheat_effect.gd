class_name PreheatEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Vorgewärmt" (Rang 5, nach Schweißbrenner, PRD Talentbäume der Zauber 7.2):
## Verliert der Brenner sein Ziel, wechselt er zuerst auf einen Gegner, der schon im Kegel war, und
## behält dort die Hitze (mit Übersprung sonst die Hälfte).

@export_group("Vorgewärmt")
## So viel Prozent der Hitze behält er (größer als 0, höchstens 100). Beispiel: 100.
@export var keep_percent: float = 100.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.cone_keep_percent = maxf(talents.cone_keep_percent, keep_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_preheat(keep_percent)


func validate() -> Array[String]:
	return _find_percent_problems(keep_percent)
