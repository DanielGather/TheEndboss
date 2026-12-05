class_name LanceFanEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Eisspeer-Fächer" (Rang 4, Form, PRD Talentbäume der Zauber 7.1): Statt einer
## Lanze fliegen mehrere dünne Lanzen nacheinander auf dasselbe Ziel, je mit einem Anteil des
## Schadens, ohne Durchschlag. Mit Mehrfachprojektilen oder Feuerring wird jede Lanze zu einem
## Fächer, höchstens so viele Lanzen je Wurf.

@export_group("Eisspeer-Fächer")
## Lanzen je Fächer (mindestens 2). Beispiel: 3.
@export var lance_count: int = 3
## Schaden jeder Lanze in Prozent eines Wurfs (größer als 0, höchstens 100). Beispiel: 45.
@export var damage_percent: float = 45.0
## Abstand zwischen zwei Lanzen in Millisekunden (größer als 0). Beispiel: 100.
@export var delay_ms: float = 100.0
## Höchstens so viele Lanzen je Wurf (mindestens so viele wie ein Fächer). Beispiel: 15.
@export var max_lances: int = 15


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.form = FrostLanceTalents.Form.FAN
	talents.fan_count = maxi(talents.fan_count, lance_count)
	talents.fan_damage_percent = maxf(talents.fan_damage_percent, damage_percent)
	talents.fan_delay_ms = delay_ms
	talents.fan_max_lances = maxi(talents.fan_max_lances, max_lances)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_fan(lance_count, damage_percent, delay_ms)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if lance_count < 2:
		problems.append("lance_count muss mindestens 2 sein (ist %d)." % lance_count)
	problems.append_array(_find_percent_problems(damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("delay_ms", delay_ms))
	if max_lances < lance_count:
		problems.append("max_lances muss mindestens lance_count sein (ist %d)." % max_lances)
	return problems
