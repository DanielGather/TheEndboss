class_name AimCursorConfig
extends Resource
## Fadenkreuz und Ziellinie der Arena (`aimCursor.visuals.ts` in TheIdle, "Feuerball mit
## Maus-Zielen"). Das Fadenkreuz ersetzt den Mauszeiger in der Arena; die Linie führt von der
## Spielfigur dorthin. In der Referenz standen die Zahlen als Konstanten im Code, hier sind es
## Config-Werte (Regel 8). Alle Längen in Arena-Einheiten.

@export_group("Fadenkreuz")
## Länge vom Mittelpunkt bis zum äußeren Ende jedes der vier Arme. Referenzwert
## (`CROSSHAIR_OUTER`): 14.
@export var crosshair_outer: float = 14.0
## Lücke in der Mitte: Die Arme beginnen so weit vom Mittelpunkt. Referenzwert
## (`CROSSHAIR_GAP`): 4.
@export var crosshair_gap: float = 4.0
## Breite der Linien des Fadenkreuzes. Referenzwert (`width`): 2.
@export var crosshair_width: float = 2.0
## Farbe, wenn der Feuerball bereit ist. Referenzwert (`READY_COLOR`): 0xffffff.
@export var ready_color: Color = Color8(0xff, 0xff, 0xff)
## Farbe während der Abklingzeit. Referenzwert (`COOLDOWN_COLOR`): 0x777777.
@export var cooldown_color: Color = Color8(0x77, 0x77, 0x77)

@export_group("Ziellinie")
## Breite der Linie von der Spielfigur zum Fadenkreuz. Referenzwert (`width`): 1.5.
@export var aim_line_width: float = 1.5
## Farbe der Ziellinie (das Alpha ist die Deckkraft). Referenzwert: weiß (0xffffff) mit Alpha 0,25.
@export var aim_line_color: Color = Color(1.0, 1.0, 1.0, 0.25)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(crosshair_gap) or crosshair_gap < 0.0:
		problems.append(
			"crosshair_gap muss endlich und mindestens 0 sein (ist %s)." % crosshair_gap
		)
	elif not is_finite(crosshair_outer) or crosshair_outer <= crosshair_gap:
		problems.append(
			(
				"crosshair_outer muss endlich und größer als crosshair_gap sein (ist %s, Lücke %s)."
				% [crosshair_outer, crosshair_gap]
			)
		)
	if not is_finite(crosshair_width) or crosshair_width <= 0.0:
		problems.append(
			"crosshair_width muss endlich und größer als 0 sein (ist %s)." % crosshair_width
		)
	if not is_finite(aim_line_width) or aim_line_width <= 0.0:
		problems.append(
			"aim_line_width muss endlich und größer als 0 sein (ist %s)." % aim_line_width
		)
	return problems
