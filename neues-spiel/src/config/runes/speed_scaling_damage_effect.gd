class_name SpeedScalingDamageEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Sturmschritt (PRD Kettenblitz/Pulsschlag 6, Etappe 9): mehr Schaden je
## Schritt Bewegungstempo über dem Grundwert der Figur (`CharacterConfig.move_speed`, anteilig, nie
## weniger als ohne Rune); ein Wurf im Stillstand macht dafür weniger Schaden. Mehrere zählen nicht
## doppelt: Es gilt der größte Zuschlag und der größte Abzug.

## Zuschlag auf den Schaden in Prozent je Schritt Bewegungstempo (über 0). Beispiel: 1,5.
@export var damage_percent_per_step: float = 1.0
## So viel Bewegungstempo ist ein Schritt (über 0). Beispiel: 10.
@export var speed_step: float = 10.0
## Abzug vom Schaden eines Wurfs im Stillstand in Prozent (0 bis 90). Beispiel: 20.
@export var standstill_price_percent: float = 20.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_speed_damage(damage_percent_per_step, speed_step, standstill_price_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_speed_damage(
		damage_percent_per_step, speed_step, standstill_price_percent
	)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems(
		"damage_percent_per_step", damage_percent_per_step
	)
	problems.append_array(ConfigChecks.find_positive_problems("speed_step", speed_step))
	problems.append_array(
		ConfigChecks.find_range_problems(
			"standstill_price_percent", standstill_price_percent, 0.0, 90.0
		)
	)
	return problems


## Ohne den Abzug im Stillstand (Entfesselt).
func without_price() -> AbilityUpgradeEffect:
	var free := duplicate() as SpeedScalingDamageEffect
	free.standstill_price_percent = 0.0
	return free


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln weder Wirkung noch Preis.
func stacks_with_copies() -> bool:
	return false
