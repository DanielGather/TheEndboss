class_name HeartFireWordEffect
extends RuneWordEffect
## Runenwort Herzfeuer (Blutmagie → Schwere Glut, PRD 6.3): Steht die Figur beim Wurf über der
## Schwelle ihres Lebens, macht der Wurf mehr Schaden; jeder Wurf kostet einen Anteil des maximalen
## Lebens (wie Aderlass, `CorruptionCast.pay_cost`: nie tödlich, Gebändigte Glut erlässt ihn
## nicht).

## Ab diesem Anteil des Lebens in Prozent gilt der Zuschlag (über 0, höchstens 100). Beispiel: 90.
@export var life_threshold_percent: float = 90.0
## So viel Prozent mehr Schaden über der Schwelle (über 0). Beispiel: 20.
@export var damage_bonus_percent: float = 20.0
## Kosten je Wurf in Prozent des maximalen Lebens (ab 0, unter 100). Beispiel: 1.
@export var cast_life_cost_percent: float = 1.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.rune_words.set_heart_fire(life_threshold_percent / 100.0, damage_bonus_percent)
	tally.corruption_shape.cast_life_cost_share += cast_life_cost_percent / 100.0


func _get_values() -> Dictionary[String, float]:
	return {
		"threshold": life_threshold_percent,
		"percent": damage_bonus_percent,
		"cost": cast_life_cost_percent
	}


func validate() -> Array[String]:
	var problems := _find_format_problems()
	problems.append_array(
		ConfigChecks.find_range_problems(
			"life_threshold_percent", life_threshold_percent, 0.001, 100.0
		)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("damage_bonus_percent", damage_bonus_percent)
	)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"cast_life_cost_percent", cast_life_cost_percent, 0.0, 99.0
		)
	)
	return problems
