class_name SlimeVisualConfig
extends Resource
## Wie Schleimklumpen, Spritzer und Giftpfützen eines Spuckers aussehen (Seuchen-Ghul, Wunsch von
## Daniel vom 29.11.2026). Nur Godot-Mittel, keine Sprite-Sheets: gezeichnete Pixel-Formen mit
## harten Kanten und wenigen flachen Farben, passend zur Figur (2 Bildpunkte je Pixel).
## Spielwerte (Schaden, Radius, Dauer) stehen in der `SpitterEnemyDef`.

@export_group("Farben")
## Dunkles Grün: Rand von Klumpen und Pfütze.
@export var dark_color: Color = Color8(38, 92, 28)
## Grün: Fläche.
@export var mid_color: Color = Color8(96, 170, 40)
## Helles Grün: Flecken und Blasen.
@export var light_color: Color = Color8(150, 226, 60)
## Glanzpunkt.
@export var highlight_color: Color = Color8(214, 248, 140)

@export_group("Pixel")
## Kantenlänge eines Pixels in Welt-Einheiten (wie die Figur: 2).
@export var pixel_size_px: float = 2.0

@export_group("Klumpen")
## Radius des gezeichneten Klumpens in Welt-Einheiten (unabhängig vom Treffer-Radius).
@export var glob_radius_px: float = 16.0
## Wie viele kleinere Klumpen den Schweif bilden.
@export var trail_count: int = 3
## Abstand der Schweif-Klumpen auf der Flugbahn in Millisekunden.
@export var trail_spacing_ms: float = 45.0
## Zeichenebene des fliegenden Klumpens (über allen Figuren).
@export var glob_z_index: int = 3000
## Deckkraft des Schattens unter dem fliegenden Klumpen (0 bis 1).
@export var glob_shadow_alpha: float = 0.35

@export_group("Spritzer")
## Wie lange der Spritzer beim Einschlag zu sehen ist, in Millisekunden.
@export var splash_duration_ms: float = 260.0
## Anzahl der Tropfen.
@export var splash_drop_count: int = 8
## Wie weit die Tropfen fliegen, in Welt-Einheiten.
@export var splash_distance_px: float = 46.0
## Kantenlänge eines Tropfens in Pixeln (mal `pixel_size_px`).
@export var splash_drop_pixels: int = 2

@export_group("Pfütze")
## Zeit, in der die Pfütze auf volle Größe wächst, in Millisekunden.
@export var puddle_appear_ms: float = 140.0
## Zeit am Ende der Pfütze, in der sie ausblendet, in Millisekunden.
@export var puddle_fade_ms: float = 450.0
## Anzahl der Ausbuchtungen, die den Fleck unregelmäßig machen.
@export var puddle_lobe_count: int = 5
## Größe der Ausbuchtungen relativ zum Radius (0 bis 1).
@export var puddle_lobe_scale: float = 0.42
## Anteil des Radius, den der Kern der Pfütze einnimmt (0 bis 1); die Ausbuchtungen füllen den Rest.
@export var puddle_core_scale: float = 0.72
## Breite des dunklen Rands in Pixeln (mal `pixel_size_px`).
@export var puddle_rim_pixels: int = 2
## Anzahl der Blasen.
@export var bubble_count: int = 3
## Dauer einer Blase vom Auftauchen bis zum Platzen in Millisekunden.
@export var bubble_period_ms: float = 700.0
## Größter Radius einer Blase in Welt-Einheiten.
@export var bubble_radius_px: float = 6.0
## Zeichenebene der Pfützen: unter Figuren und Gegnern, über Boden und flacher Deko.
@export var puddle_z_index: int = -800


func validate() -> Array[String]:
	var problems: Array[String] = []
	for field: String in [
		"pixel_size_px",
		"glob_radius_px",
		"trail_spacing_ms",
		"splash_duration_ms",
		"splash_distance_px",
		"puddle_appear_ms",
		"puddle_fade_ms",
		"bubble_period_ms",
		"bubble_radius_px",
	]:
		problems.append_array(ConfigChecks.find_positive_problems(field, get(field)))
	for field: String in [
		"trail_count",
		"splash_drop_count",
		"splash_drop_pixels",
		"puddle_lobe_count",
		"puddle_rim_pixels",
		"bubble_count",
	]:
		if get(field) < 0:
			problems.append("%s muss mindestens 0 sein (ist %d)." % [field, get(field)])
	for field: String in ["puddle_lobe_scale", "puddle_core_scale", "glob_shadow_alpha"]:
		var share: float = get(field)
		if share < 0.0 or share > 1.0:
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [field, share])
	return problems
