class_name MourningEmberEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Trauerglut" (Rang 3, PRD Talentbäume der Zauber 7.3): Erlischt ein Geist,
## machen die Geister eine Weile mehr Schaden; jeder Stapel mit eigener Zeit, bei voller Zahl
## ersetzt ein neuer den ältesten.

@export_group("Trauerglut")
## So viel Prozent mehr Schaden je Stapel (größer als 0, höchstens 100). Beispiel: 15.
@export var damage_percent: float = 15.0
## So lange hält ein Stapel, in Millisekunden (größer als 0). Beispiel: 5000.
@export var duration_ms: float = 5000.0
## Höchstens so viele Stapel (mindestens 1). Beispiel: 3.
@export var max_stacks: int = 3


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.mourning_damage_percent = maxf(talents.mourning_damage_percent, damage_percent)
	talents.mourning_duration_ms = maxf(talents.mourning_duration_ms, duration_ms)
	talents.mourning_max_stacks = maxi(talents.mourning_max_stacks, max_stacks)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.describe_mourning(damage_percent, duration_ms, max_stacks)


func validate() -> Array[String]:
	var problems := _find_percent_problems(damage_percent)
	problems.append_array(ConfigChecks.find_positive_problems("duration_ms", duration_ms))
	if max_stacks < 1:
		problems.append("max_stacks muss mindestens 1 sein (ist %d)." % max_stacks)
	return problems
