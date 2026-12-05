class_name TarTrapEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Pechfalle" (Rang 5, Vertiefung der Zeitbombe, PRD Talentbäume der Zauber 7.4):
## Gegner im Umkreis einer tickenden Zeitbombe sind langsamer (mit einer stärkeren Verlangsamung
## gilt die stärkere).

@export_group("Pechfalle")
## So viel Prozent langsamer (größer als 0, höchstens 100). Beispiel: 30.
@export var slow_percent: float = 30.0
## So lange hält die Verlangsamung nach dem Verlassen des Umkreises an (größer als 0).
## Beispiel: 300.
@export var memory_ms: float = 300.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.tar_slow_percent = maxf(talents.tar_slow_percent, slow_percent)
	talents.tar_memory_ms = maxf(talents.tar_memory_ms, memory_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_tar(slow_percent)


func validate() -> Array[String]:
	var problems := _find_percent_problems(slow_percent)
	problems.append_array(ConfigChecks.find_positive_problems("memory_ms", memory_ms))
	return problems
