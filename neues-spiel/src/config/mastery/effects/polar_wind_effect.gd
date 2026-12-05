class_name PolarWindEffect
extends AbilityUpgradeEffect
## Meisterkarte "Polarwind" (nach Eisspeer-Fächer und Meisterkarte, PRD Talentbäume der Zauber 7.1):
## Zersplittert das Ziel eines Fächers, lenken die übrigen Lanzen des Fächers zum nächsten Gegner;
## Stufe 2: jede Lanze macht mehr Schaden.

@export_group("Polarwind")
## So schnell lenken die übrigen Lanzen in Grad je Sekunde (größer als 0). Beispiel: 720.
@export var turn_deg_per_s: float = 720.0
## Schaden jeder Lanze des Fächers in Prozent eines Wurfs (0 = wie der Fächer, sonst höchstens 100).
## Beispiel: 60.
@export var damage_percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.polar_turn_deg_per_s = maxf(talents.polar_turn_deg_per_s, turn_deg_per_s)
	talents.fan_damage_percent = maxf(talents.fan_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_polar_wind(damage_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("turn_deg_per_s", turn_deg_per_s)
	if damage_percent != 0.0:
		problems.append_array(_find_percent_problems(damage_percent))
	return problems
