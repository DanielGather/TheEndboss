class_name StatScaling
extends Resource
## Die Skalierung eines Gegnerwerts (`StatScaling` in PRD_Dungeon_Skalierung 6.1): eine Kurve über
## die Stufe und eine über die Laufzeit. Beide Multiplikatoren werden mit dem Basiswert
## multipliziert (`EnemyStatMultipliers`).

@export_group("Kurven")
## Multiplikator je Stufe. Eingabe der Kurve ist `Stufe - 1`, Stufe 1 ergibt also immer die Basis.
## Beispiel: Exponentiell mit Faktor 1.18 = +18 % je Stufe.
@export var per_tier: ScalingCurve
## Multiplikator je Laufzeit. Eingabe der Kurve ist die Laufzeit in Minuten (Kommazahl). Beispiel:
## Linear mit 0.08 = +8 % je Minute.
@export var per_minute: ScalingCurve


## Der Multiplikator dieser Stufe (1-basiert).
func get_tier_multiplier(tier: int) -> float:
	return per_tier.evaluate(tier - 1)


## Der Multiplikator nach dieser Laufzeit in Minuten.
func get_minute_multiplier(minutes: float) -> float:
	return per_minute.evaluate(minutes)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	_append_curve_problems(problems, "per_tier", per_tier)
	_append_curve_problems(problems, "per_minute", per_minute)
	return problems


func _append_curve_problems(
	problems: Array[String], property_name: String, curve: ScalingCurve
) -> void:
	if curve == null:
		problems.append("%s fehlt." % property_name)
		return
	for curve_problem in curve.validate():
		problems.append("%s: %s" % [property_name, curve_problem])
