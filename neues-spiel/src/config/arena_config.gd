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

@export_group("Start")
## Abstand der Startposition der Spielfigur vom unteren Rand der Arena; waagerecht steht sie in
## der Mitte. In BossGame.ts stand der Wert fest im Code (`ARENA_CONFIG.height - 120`), hier ist er
## ein Config-Wert (Regel 8). Zwischen 0 und der Höhe.
@export var player_start_bottom_margin: float = 120.0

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


## Wo der Boss beginnt: in der Mitte der Arena (`BossGame.mount` in TheIdle: `width / 2, height /
## 2`).
func get_boss_start_position() -> Vector2:
	return Vector2(width / 2.0, height / 2.0)


## Wo die Spielfigur beginnt: in der Mitte, `player_start_bottom_margin` über dem unteren Rand.
func get_player_start_position() -> Vector2:
	return Vector2(width / 2.0, height - player_start_bottom_margin)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(width) or width <= 0.0:
		problems.append("width muss endlich und größer als 0 sein (ist %s)." % width)
	if not is_finite(height) or height <= 0.0:
		problems.append("height muss endlich und größer als 0 sein (ist %s)." % height)
	if (
		not is_finite(player_start_bottom_margin)
		or player_start_bottom_margin < 0.0
		or player_start_bottom_margin > height
	):
		problems.append(
			(
				"player_start_bottom_margin muss zwischen 0 und der Höhe liegen (ist %s)."
				% player_start_bottom_margin
			)
		)
	return problems
