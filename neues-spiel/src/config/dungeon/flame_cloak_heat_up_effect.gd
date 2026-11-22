class_name FlameCloakHeatUpEffect
extends AbilityUpgradeEffect
## Wandlung des Flammenmantels „Aufheizen“ (PRD Fähigkeiten-Wandlung 4.3): Je Tick, den ein Gegner
## ununterbrochen in der Aura bleibt, nimmt er mehr Schaden von ihr (`HeatStacks`); wer die Aura
## verlässt, verliert die Stapel. Preis: weniger Grundschaden. Faktoren auf die effektiven Werte
## (Regel 9).

@export_group("Aufheizen")
## Mehr Schaden je Stapel in Prozent (größer als 0). Beispiel: 15.
@export var bonus_per_tick_percent: float = 15.0
## Höchstens so viele Stapel (mindestens 1). Beispiel: 10 (+150 %).
@export var max_stacks: int = 10

@export_group("Preis")
## Faktor auf den Schaden je Tick (größer als 0, höchstens 1). Beispiel: 0,6 = −40 %.
@export var damage_multiplier: float = 0.6


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.cloak_heat_up = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_damage_price(damage_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_positive_problems("bonus_per_tick_percent", bonus_per_tick_percent)
	)
	if max_stacks < 1:
		problems.append("max_stacks muss mindestens 1 sein (ist %d)." % max_stacks)
	if not is_finite(damage_multiplier) or damage_multiplier <= 0.0 or damage_multiplier > 1.0:
		problems.append(
			"damage_multiplier muss größer als 0 und höchstens 1 sein (ist %s)." % damage_multiplier
		)
	return problems
