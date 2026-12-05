class_name LureRuneEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Lockrune" (Rang 2, PRD Talentbäume der Zauber 7.4): Scharfe Minen locken
## Gegner im Umkreis an: Sie laufen auf die nächste Mine zu statt auf die Figur (auch Fernkämpfer).
## Ein Laufziel, kein Zug: Zieht Strudel, gilt der Zug.

@export_group("Lockrune")
## Umkreis um eine scharfe Mine, in dem Gegner angelockt werden (größer als 0). Beispiel: 140.
@export var radius_px: float = 140.0
## So lange folgt ein Gegner der Mine noch, wenn er den Umkreis verlässt oder sie zündet
## (größer als 0). Beispiel: 300.
@export var memory_ms: float = 300.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.lure_radius_px = maxf(talents.lure_radius_px, radius_px)
	talents.lure_memory_ms = maxf(talents.lure_memory_ms, memory_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.describe_lure(radius_px)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(ConfigChecks.find_positive_problems("memory_ms", memory_ms))
	return problems
