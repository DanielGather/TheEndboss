class_name CoupDeGraceBonusDef
extends CorruptionBonusDef
## Gnadenstoß (PRD Barriere/Schwarzglut/Verderben 6.4): Ein Gegner, der nach dem Treffer unter der
## Schwelle steht, stirbt sofort (an Schilden vorbei). Bosse sterben nicht, sie nehmen unter der
## Schwelle stattdessen mehr Schaden.

@export_group("Gnadenstoß")
## Schwelle in Prozent des vollen Lebens (über 0, unter 100). Beispiel: 10.
@export var life_threshold_percent: float = 10.0
## Zuschlag auf den Schaden gegen einen Boss unter der Schwelle in Prozent (über 0). Beispiel: 30.
@export var boss_damage_bonus_percent: float = 30.0


func add_to(shape: CorruptionShape, _element: Element.Kind) -> void:
	shape.execute_threshold = maxf(shape.execute_threshold, life_threshold_percent / 100.0)
	shape.boss_execute_damage_bonus += boss_damage_bonus_percent / 100.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"threshold": _format(life_threshold_percent),
		"boss_percent": _format(boss_damage_bonus_percent),
	}


func validate() -> Array[String]:
	var problems := super()
	problems.append_array(
		_find_positive_percent_problems("life_threshold_percent", life_threshold_percent)
	)
	if life_threshold_percent >= 100.0:
		problems.append(
			"life_threshold_percent muss unter 100 liegen (ist %s)." % life_threshold_percent
		)
	problems.append_array(
		_find_positive_percent_problems("boss_damage_bonus_percent", boss_damage_bonus_percent)
	)
	return problems
