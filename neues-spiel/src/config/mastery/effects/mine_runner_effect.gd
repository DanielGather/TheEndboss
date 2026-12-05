class_name MineRunnerEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Minenläufer" (Rang 6, PRD Talentbäume der Zauber 7.4): Läuft die Figur über
## eine eigene Mine, ist sie eine Zeit lang schneller (die Mine zündet nicht). Nur am Hauptzauber.

@export_group("Minenläufer")
## So viel Prozent schneller (größer als 0). Beispiel: 25.
@export var speed_percent: float = 25.0
## So lange, in Millisekunden (größer als 0). Beispiel: 1500.
@export var duration_ms: float = 1500.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.runner_speed_percent = maxf(talents.runner_speed_percent, speed_percent)
	talents.runner_duration_ms = maxf(talents.runner_duration_ms, duration_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_runner(speed_percent, duration_ms)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("speed_percent", speed_percent)
	problems.append_array(ConfigChecks.find_positive_problems("duration_ms", duration_ms))
	return problems
