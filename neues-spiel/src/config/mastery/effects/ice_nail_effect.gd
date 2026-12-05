class_name IceNailEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Eisnagel" (Rang 2, PRD Talentbäume der Zauber 7.1): Das erste Ziel jeder
## Lanze steht kurz still (es läuft nicht, greift aber an; Elite kürzer), höchstens einmal je Sperre
## und Gegner. Kein Frost-Talent: wirkt bei jedem Element.

@export_group("Eisnagel")
## So lange steht das erste Ziel still, in Millisekunden (größer als 0). Beispiel: 800.
@export var hold_ms: float = 800.0
## So lange steht ein Elite-Gegner still, in Millisekunden (größer als 0). Beispiel: 400.
@export var elite_hold_ms: float = 400.0
## So lange hält danach kein weiterer Nagel denselben Gegner, in Millisekunden (größer als 0).
## Beispiel: 3000.
@export var lockout_ms: float = 3000.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.nail_ms = maxf(talents.nail_ms, hold_ms)
	talents.nail_elite_ms = maxf(talents.nail_elite_ms, elite_hold_ms)
	talents.nail_lockout_ms = maxf(talents.nail_lockout_ms, lockout_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.describe_ice_nail(hold_ms, elite_hold_ms, lockout_ms)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("hold_ms", hold_ms)
	problems.append_array(ConfigChecks.find_positive_problems("elite_hold_ms", elite_hold_ms))
	problems.append_array(ConfigChecks.find_positive_problems("lockout_ms", lockout_ms))
	return problems
