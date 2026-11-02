@abstract class_name ScalingCurve
extends Resource
## Basis aller Skalierungs-Kurven (`ScalingCurve` in PRD_Dungeon_Skalierung 5): Eine Kurve rechnet
## aus einer Eingabe `x` einen Multiplikator aus (1 = keine Veränderung). Jede Art (`mode` des PRD)
## ist eine eigene Klasse mit ihren Pflichtfeldern (Regel 4): `NoScalingCurve`,
## `LinearScalingCurve`, `ExponentialScalingCurve`, `TableScalingCurve`.
##
## Was `x` ist, bestimmt der Verwender: bei Stufen-Kurven `Stufe - 1` (Stufe 1 ergibt immer 1), bei
## Zeit-Kurven die Laufzeit in Minuten (Kommazahl, z. B. 2,5).

@export_group("Grenzen")
## Kleinster Multiplikator, den die Kurve liefert. -INF = keine untere Grenze. Beispiel: 0.5 =
## Gegner werden nie schwächer als die Hälfte ihrer Basiswerte.
@export var min_multiplier: float = -INF
## Größter Multiplikator, den die Kurve liefert. INF = keine obere Grenze. Beispiel: 1.5 = höchstens
## +50 % (z. B. beim Tempo, damit das Ausweichen spielbar bleibt).
@export var max_multiplier: float = INF


## Der Multiplikator bei `x`, auf `min_multiplier` bis `max_multiplier` begrenzt (`evalCurve`).
func evaluate(x: float) -> float:
	return clampf(_compute(x), min_multiplier, max_multiplier)


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Eine Unterklasse hängt ihre Werte an.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if is_nan(min_multiplier) or is_nan(max_multiplier) or min_multiplier > max_multiplier:
		problems.append(
			(
				"min_multiplier (%s) darf nicht über max_multiplier (%s) liegen."
				% [min_multiplier, max_multiplier]
			)
		)
	return problems


## Der Multiplikator vor der Begrenzung.
@abstract func _compute(x: float) -> float
