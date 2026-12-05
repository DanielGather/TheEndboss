class_name OverheatEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Überhitzen" (Rang 2, PRD Talentbäume der Zauber 7.2): Bei voller Hitze steigt
## sie weiter, langsamer als bisher, bis zu einer höheren Grenze. Der gebundene Strahl brennt zu
## kurz, um sie zu erreichen.

@export_group("Überhitzen")
## So viel Prozent steigt die Hitze über die volle Hitze hinaus (größer als 0). Beispiel: 50
## (+100 % → +150 %).
@export var extra_percent: float = 50.0
## Eine Stufe über der vollen Hitze je so vielen Millisekunden (größer als 0). Beispiel: 1000
## (statt 500).
@export var step_ms: float = 1000.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.overheat_percent = maxf(talents.overheat_percent, extra_percent)
	talents.overheat_step_ms = maxf(talents.overheat_step_ms, step_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.describe_overheat(extra_percent, step_ms)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("extra_percent", extra_percent)
	problems.append_array(ConfigChecks.find_positive_problems("step_ms", step_ms))
	return problems
