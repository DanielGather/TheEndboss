class_name TwinPulseEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Zwillingspuls" (Rang 4, Form, PRD Talentbäume der Zauber 6): Jeder Wurf sind
## mehrere Pulse im Abstand, jeder mit einem Anteil des Schadens; die späteren kommen um die Figur,
## wo sie dann steht. Mit dem Schlüsselknoten Zauberecho wiederholt sich der ganze Wurf.

@export_group("Zwillingspuls")
## So viele Pulse je Wurf (mindestens 2). Beispiel: 2.
@export var pulse_count: int = 2
## Abstand zwischen zwei Pulsen in Millisekunden (größer als 0). Beispiel: 250.
@export var delay_ms: float = 250.0
## Schaden jedes Pulses in Prozent eines Wurfs (größer als 0, höchstens 100). Beispiel: 60.
@export var damage_percent: float = 60.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.form = PulseTalents.Form.TWIN_PULSE
	talents.twin_pulse_count = maxi(talents.twin_pulse_count, pulse_count)
	talents.twin_delay_ms = delay_ms
	talents.twin_damage_percent = maxf(talents.twin_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_twin_pulse(pulse_count, delay_ms, damage_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if pulse_count < 2:
		problems.append("pulse_count muss mindestens 2 sein.")
	problems.append_array(ConfigChecks.find_positive_problems("delay_ms", delay_ms))
	problems.append_array(_find_percent_problems(damage_percent))
	return problems
