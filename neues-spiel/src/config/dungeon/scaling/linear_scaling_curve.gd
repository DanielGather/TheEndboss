class_name LinearScalingCurve
extends ScalingCurve
## Lineare Skalierung (`mode: 'linear'`): Multiplikator = 1 + `per_step` mal `x`.

@export_group("Verlauf")
## Zuwachs je Schritt (Stufe oder Minute) als Anteil. Beispiel: 0.05 = +5 % je Schritt, Stufe 11
## (x = 10) ergibt x1,5. Negativ = wird schwächer.
@export var per_step: float = 0.0


func _compute(x: float) -> float:
	return 1.0 + per_step * x


func validate() -> Array[String]:
	var problems := super.validate()
	if not is_finite(per_step):
		problems.append("per_step muss endlich sein (ist %s)." % per_step)
	return problems
