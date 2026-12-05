class_name UnstableBonusDef
extends CorruptionBonusDef
## Instabil (PRD Barriere/Schwarzglut/Verderben 6.4, zweischneidig): Ein Teil der Würfe kommt
## doppelt (die zweite Kopie leicht gedreht), ein Teil fällt aus (`CorruptionCast.roll_copies`).

@export_group("Instabil")
## Chance je Wurf, dass er doppelt kommt, in Prozent (über 0). Beispiel: 15.
@export var double_chance_percent: float = 15.0
## Chance je Wurf, dass er ausfällt (die Abklingzeit läuft trotzdem), in Prozent (über 0).
## Zusammen mit `double_chance_percent` höchstens 100. Beispiel: 10.
@export var fizzle_chance_percent: float = 10.0
## Um so viele Grad ist die zweite Kopie gegen die erste gedreht, damit beide sichtbar sind
## (0 bis 90). Beispiel: 8.
@export var double_angle_deg: float = 8.0


func add_to(shape: CorruptionShape, _element: Element.Kind) -> void:
	shape.double_cast_chance += double_chance_percent / 100.0
	shape.fizzle_chance += fizzle_chance_percent / 100.0
	shape.double_cast_angle_deg = maxf(shape.double_cast_angle_deg, double_angle_deg)


## Gebändigt: Kein Wurf fällt mehr aus.
func tamed() -> CorruptionBonusDef:
	var copy := duplicate() as UnstableBonusDef
	copy.fizzle_chance_percent = 0.0
	return copy


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"double_percent": _format(double_chance_percent),
		"fizzle_percent": _format(fizzle_chance_percent),
	}


func validate() -> Array[String]:
	var problems := super()
	problems.append_array(
		_find_positive_percent_problems("double_chance_percent", double_chance_percent)
	)
	problems.append_array(
		_find_positive_percent_problems("fizzle_chance_percent", fizzle_chance_percent)
	)
	if double_chance_percent + fizzle_chance_percent > 100.0:
		problems.append("double_chance_percent + fizzle_chance_percent liegen über 100.")
	if not (double_angle_deg >= 0.0 and double_angle_deg <= 90.0):
		problems.append(
			"double_angle_deg muss zwischen 0 und 90 liegen (ist %s)." % double_angle_deg
		)
	return problems
