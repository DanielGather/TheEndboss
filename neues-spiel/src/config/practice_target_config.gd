class_name PracticeTargetConfig
extends Resource
## Das Übungsziel, die Debug-Hilfe der Phase 7b (es gibt keine Entsprechung in TheIdle): ein Kreis
## in der Arena mit Leben, an dem sich die Angriffe der Spielfigur ohne Boss prüfen lassen. Er
## erscheint nur im Debug-Build und bleibt als Debug-Hilfe. Die Werte sind eigene Startwerte. Der
## Kreis ist zugleich die Hitbox: Es gibt kein Bild, deshalb keine getrennten Größen.

@export_group("Lage und Größe")
## Mittelpunkt des Kreises in Arena-Einheiten. Standard: in der Mitte, weit weg vom Start der
## Spielfigur (unten).
@export var position: Vector2 = Vector2(900.0, 300.0)
## Radius des Kreises (zugleich der Trefferradius) in Arena-Einheiten.
@export var radius: float = 60.0

@export_group("Leben")
## Das volle Leben. Ist es aufgebraucht, füllt es sich wieder und der Zähler "besiegt" steigt.
@export var max_hp: float = 100.0

@export_group("Farben")
## Füllung des Kreises (das Alpha ist die Deckkraft).
@export var fill_color: Color = Color(0.7, 0.23, 0.23, 0.35)
## Rand des Kreises.
@export var outline_color: Color = Color(1.0, 0.8, 0.8, 0.9)
## Breite der Randlinie in Arena-Einheiten.
@export var outline_width: float = 3.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not position.is_finite():
		problems.append("position muss endlich sein (ist %s)." % position)
	if not is_finite(radius) or radius <= 0.0:
		problems.append("radius muss endlich und größer als 0 sein (ist %s)." % radius)
	if not is_finite(max_hp) or max_hp <= 0.0:
		problems.append("max_hp muss endlich und größer als 0 sein (ist %s)." % max_hp)
	if not is_finite(outline_width) or outline_width <= 0.0:
		problems.append(
			"outline_width muss endlich und größer als 0 sein (ist %s)." % outline_width
		)
	return problems
