class_name EmberBuildupEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Glutstau" (Rang 6, PRD Talentbäume der Zauber 6): Jeder Puls eines Wurfs, der
## nichts trifft, macht den nächsten Puls mit Treffern stärker, bis zu einer Obergrenze. Im Dungeon
## pulst der Zauber nur mit Gegnern im Radius; leer bleibt ein Puls, wenn sie vorher sterben oder
## weglaufen (auch die späteren Pulse des Zwillingspulses). Der Dornenschlag zählt nicht.

@export_group("Glutstau")
## Zuschlag je Puls ohne Treffer in Prozent (größer als 0). Beispiel: 15.
@export var percent_per_miss: float = 15.0
## Höchster Zuschlag in Prozent (größer als 0). Beispiel: 45.
@export var max_percent: float = 45.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.buildup_percent_per_miss = maxf(talents.buildup_percent_per_miss, percent_per_miss)
	talents.buildup_max_percent = maxf(talents.buildup_max_percent, max_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_buildup(percent_per_miss, max_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("percent_per_miss", percent_per_miss)
	problems.append_array(ConfigChecks.find_positive_problems("max_percent", max_percent))
	return problems
