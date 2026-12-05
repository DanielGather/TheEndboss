class_name PulseSlowEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Nachdruck" (Rang 6, PRD Talentbäume der Zauber 6): Jeder Getroffene ist eine
## Zeit lang langsamer. Mit Unterkühlung (Kälte) oder Gegenwind gilt die stärkere Verlangsamung.

@export_group("Nachdruck")
## So viel Prozent langsamer (größer als 0, höchstens 100). Beispiel: 20.
@export var slow_percent: float = 20.0
## So lange in Millisekunden (größer als 0). Beispiel: 1500.
@export var duration_ms: float = 1500.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.slow_percent = maxf(talents.slow_percent, slow_percent)
	talents.slow_ms = maxf(talents.slow_ms, duration_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_slow(slow_percent, duration_ms)


func validate() -> Array[String]:
	var problems := _find_percent_problems(slow_percent)
	problems.append_array(ConfigChecks.find_positive_problems("duration_ms", duration_ms))
	return problems
