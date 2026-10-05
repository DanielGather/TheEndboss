class_name ArenaConfig
extends Resource
## Der feste logische Raum der Boss-Arena (ARENA_CONFIG in arena.config.ts). Die Spiellogik
## rechnet nur in diesen Einheiten; die echte Fenstergröße ist allein Sache der Einpassung
## (`Camera2D`-Zoom, Beschluss 12), die Koordinaten bleiben 1:1.

@export_group("Größe")
## Breite des logischen Raums. Referenzwert (width): 1800.
@export var width: float = 1800.0
## Höhe des logischen Raums, 16:9 zur Breite. Referenzwert (height): 1013.
@export var height: float = 1013.0

@export_group("Farben")
## Füllt den Platz außerhalb der eingepassten Arena, wenn das Fenster nicht 16:9 ist.
## Referenzwert (letterboxColor): 0x0a0a0d.
@export var letterbox_color: Color = Color8(0x0a, 0x0a, 0x0d)
## Boden der Arena. In der Referenz stand die Farbe fest in BossGame.ts (0x14161c), hier ist sie ein
## Config-Wert (Regel 8).
@export var background_color: Color = Color8(0x14, 0x16, 0x1c)


## Breite und Höhe als Vektor (für die Domain-Funktionen und die Einpassung).
func get_size() -> Vector2:
	return Vector2(width, height)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(width) or width <= 0.0:
		problems.append("width muss endlich und größer als 0 sein (ist %s)." % width)
	if not is_finite(height) or height <= 0.0:
		problems.append("height muss endlich und größer als 0 sein (ist %s)." % height)
	return problems
