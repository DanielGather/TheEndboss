class_name StatRange
extends Resource
## Basiswert und Grenzen eines Charakterwerts (StatRange in character.config.ts).
## Prozentwerte als Dezimalzahl (0.05 = 5 %).

@export_group("Werte")
## Basiswert jedes Charakters. Wird nicht im Spielstand gespeichert, eine Änderung wirkt deshalb
## sofort für jeden Charakter.
@export var default_value: float = 0.0
## Untergrenze der Endwerte (nach allen Boni).
@export var min_value: float = 0.0
## Obergrenze der Endwerte. INF (Standard) heißt "kein Cap", z. B. bei Leben und Schaden.
@export var max_value: float = INF


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(default_value):
		problems.append("default_value ist keine endliche Zahl (%s)." % default_value)
	if not is_finite(min_value):
		problems.append("min_value ist keine endliche Zahl (%s)." % min_value)
	if is_nan(max_value):
		problems.append("max_value ist keine Zahl.")
	if not problems.is_empty():
		return problems

	if min_value > max_value:
		problems.append("min_value (%s) ist größer als max_value (%s)." % [min_value, max_value])
	if default_value < min_value or default_value > max_value:
		problems.append(
			(
				"default_value (%s) liegt außerhalb von min_value (%s) und max_value (%s)."
				% [default_value, min_value, max_value]
			)
		)
	return problems
