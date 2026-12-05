class_name BigGameHunterBonusDef
extends CorruptionBonusDef
## Großwildjäger (PRD Barriere/Schwarzglut/Verderben 6.4): mehr Schaden gegen Elite und Bosse,
## weniger gegen normale Gegner.

@export_group("Großwildjäger")
## Zuschlag auf den Schaden gegen Elite und Bosse in Prozent (über 0). Beispiel: 25.
@export var strong_damage_bonus_percent: float = 25.0
## Abzug vom Schaden gegen normale Gegner in Prozent (0 bis unter 100). Beispiel: 15.
@export var normal_damage_price_percent: float = 15.0


func add_to(shape: CorruptionShape, _element: Element.Kind) -> void:
	shape.strong_damage_bonus += strong_damage_bonus_percent / 100.0
	shape.normal_damage_price += normal_damage_price_percent / 100.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"strong_percent": _format(strong_damage_bonus_percent),
		"normal_percent": _format(normal_damage_price_percent),
	}


func validate() -> Array[String]:
	var problems := super()
	problems.append_array(
		_find_positive_percent_problems("strong_damage_bonus_percent", strong_damage_bonus_percent)
	)
	if normal_damage_price_percent < 0.0 or normal_damage_price_percent >= 100.0:
		problems.append(
			(
				"normal_damage_price_percent muss von 0 bis unter 100 liegen (ist %s)."
				% normal_damage_price_percent
			)
		)
	return problems
