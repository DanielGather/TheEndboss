class_name ExponentialScalingCurve
extends ScalingCurve
## Exponentielle Skalierung (`mode: 'exponential'`): Multiplikator = `factor` hoch `x`.

@export_group("Verlauf")
## Faktor je Schritt (Stufe oder Minute), größer als 0. Beispiel: 1.18 = +18 % je Schritt, Stufe 10
## (x = 9) ergibt etwa x4,4. Unter 1 = wird schwächer.
@export var factor: float = 1.0


func _compute(x: float) -> float:
	return pow(factor, x)


func validate() -> Array[String]:
	var problems := super.validate()
	problems.append_array(ConfigChecks.find_positive_problems("factor", factor))
	return problems
