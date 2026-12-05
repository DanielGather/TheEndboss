class_name LastStrikeEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Letzter Schlag" (Rang 8, PRD Talentbäume der Zauber 6): Unter einem Anteil am
## Leben pulst der Pulsschlag schneller (die Abklingzeit geteilt durch 1 + Tempo). Mit dem
## Schlüsselknoten Am Abgrund (Leben höchstens 35 %) gilt es, sobald ein Punkt Leben fehlt.

@export_group("Letzter Schlag")
## Unter so viel Prozent Leben (größer als 0, höchstens 100). Beispiel: 35.
@export var hp_percent: float = 35.0
## So viel Prozent schneller (größer als 0). Beispiel: 25.
@export var speed_percent: float = 25.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.last_strike_hp_percent = maxf(talents.last_strike_hp_percent, hp_percent)
	talents.last_strike_speed_percent = maxf(talents.last_strike_speed_percent, speed_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_last_strike(hp_percent, speed_percent)


func validate() -> Array[String]:
	var problems := _find_percent_problems(hp_percent)
	problems.append_array(ConfigChecks.find_positive_problems("speed_percent", speed_percent))
	return problems
