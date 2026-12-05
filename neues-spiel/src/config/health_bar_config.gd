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

@export_group("Grenze des Lebens")
## Farbe der senkrechten Marke an der Grenze, bis zu der sich das Leben füllt (Schlüsselknoten Am
## Abgrund, PRD Berufungen und Passivbaum F4). Hell, damit sie auf Hintergrund und Füllung sichtbar
## ist; nur Leisten mit Grenze zeigen sie.
@export var life_cap_mark_color: Color = Color(1.0, 0.92, 0.75, 1.0)
## Breite dieser Marke in Arena-Einheiten.
@export var life_cap_mark_width: float = 1.5
## Abdunklung des Teils der Leiste hinter der Grenze, den das Leben nie erreicht (zeigt die Grenze
## auch ohne Farbe). Das Alpha ist die Deckkraft.
@export var life_cap_blocked_color: Color = Color(0.0, 0.0, 0.0, 0.5)

@export_group("Zahl")
## Steht das Leben als Zahl ("aktuell / maximal") mittig im Balken? Nur Leisten, deren Aufrufer
## `show_health` benutzt, zeigen sie. Neu gegenüber der Referenz (dort ohne Zahl).
@export var shows_value: bool = false
## Schriftgröße der Zahl in Arena-Einheiten. Sollte kleiner als die Höhe der Leiste sein.
@export var value_font_size_px: int = 12
## Farbe der Zahl.
@export var value_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## Farbe des Rands um die Zahl (hält sie auf heller und dunkler Füllung lesbar).
@export var value_outline_color: Color = Color(0.0, 0.0, 0.0, 1.0)
## Dicke des Rands um die Zahl in Arena-Einheiten.
@export var value_outline_size_px: int = 3


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if value_font_size_px < 1:
		problems.append("value_font_size_px muss mindestens 1 sein (ist %s)." % value_font_size_px)
	if value_outline_size_px < 0:
		problems.append(
			"value_outline_size_px muss mindestens 0 sein (ist %s)." % value_outline_size_px
		)
	if not is_finite(width) or width <= 0.0:
		problems.append("width muss endlich und größer als 0 sein (ist %s)." % width)
	if not is_finite(height) or height <= 0.0:
		problems.append("height muss endlich und größer als 0 sein (ist %s)." % height)
	if not is_finite(corner_radius) or corner_radius < 0.0:
		problems.append(
			"corner_radius muss endlich und mindestens 0 sein (ist %s)." % corner_radius
		)
	if not is_finite(life_cap_mark_width) or life_cap_mark_width < 0.0:
		problems.append(
			"life_cap_mark_width muss endlich und mindestens 0 sein (ist %s)." % life_cap_mark_width
		)
	if not is_finite(offset_y):
		problems.append("offset_y muss eine endliche Zahl sein (ist %s)." % offset_y)
	return problems
