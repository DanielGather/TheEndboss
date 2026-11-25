class_name SteadyHandViewConfig
extends Resource
## Das Zeichen über der Lebensleiste, solange das Talent Ruhige Hand wirkt. Größe und Lage sind
## unabhängig von Figur und Lebensleiste.

@export_group("Symbol")
## Das gezeigte Symbol.
@export var icon_texture: Texture2D
## Seitenlänge des Symbols in Arena-Einheiten (größer als 0).
@export var icon_size_px: float = 30.0
## Abstand von der Körpermitte zur Mitte des Symbols (nach oben). Die Leiste liegt bei 50.
@export var offset_y: float = 76.0

@export_group("Leuchten")
## Farbe des Scheins hinter dem Symbol.
@export var glow_color: Color = Color(1.0, 0.5, 0.12, 0.35)
## Radius des Scheins in Arena-Einheiten (größer als 0).
@export var glow_radius_px: float = 21.0
## Farbe des Rings um das Symbol.
@export var ring_color: Color = Color(1.0, 0.75, 0.3, 0.95)
## Breite des Rings in Arena-Einheiten (größer als 0).
@export var ring_width_px: float = 2.5
## Tiefe über der Lebensleiste.
@export var z_index: int = 3150


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if icon_texture == null:
		problems.append("icon_texture fehlt.")
	for property_name: String in ["icon_size_px", "glow_radius_px", "ring_width_px"]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	return problems
