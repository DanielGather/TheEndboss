class_name HealthBarConfig
extends Resource
## Die dezente Lebensleiste über einer Figur (`healthBar` in player.config.ts und warlock.config.ts
## in TheIdle, beide mit denselben Feldern). Größe und Lage sind unabhängig von der Skalierung der
## Figur einstellbar, damit sich Optik und Position getrennt abstimmen lassen.

@export_group("Größe")
## Breite der Leiste in Arena-Einheiten. Referenzwert beim Spieler (width): 50.
@export var width: float = 50.0
## Höhe der Leiste in Arena-Einheiten. Referenzwert beim Spieler (height): 6.
@export var height: float = 6.0
## Radius der Ecken. 0 = eckig. Referenzwert beim Spieler (cornerRadius): 3.
@export var corner_radius: float = 3.0

@export_group("Lage")
## Abstand von der Körpermitte der Figur zur Unterkante der Leiste (Arena-Einheiten, nach oben).
## Bewusst ein eigener Wert statt aus der Skalierung berechnet. Referenzwert beim Spieler
## (offsetY): 50.
@export var offset_y: float = 50.0

@export_group("Farben")
## Hintergrund der Leiste. Das Alpha ist die Deckkraft (Referenz: backgroundColor 0x000000 mit
## backgroundAlpha 0.35).
@export var background_color: Color = Color(0.0, 0.0, 0.0, 0.35)
## Füllung für das verbliebene Leben. Referenzwert (fillColor): 0xb33a3a.
@export var fill_color: Color = Color8(0xb3, 0x3a, 0x3a)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(width) or width <= 0.0:
		problems.append("width muss endlich und größer als 0 sein (ist %s)." % width)
	if not is_finite(height) or height <= 0.0:
		problems.append("height muss endlich und größer als 0 sein (ist %s)." % height)
	if not is_finite(corner_radius) or corner_radius < 0.0:
		problems.append(
			"corner_radius muss endlich und mindestens 0 sein (ist %s)." % corner_radius
		)
	if not is_finite(offset_y):
		problems.append("offset_y muss eine endliche Zahl sein (ist %s)." % offset_y)
	return problems
