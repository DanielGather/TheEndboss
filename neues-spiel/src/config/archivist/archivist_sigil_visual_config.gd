class_name ArchivistSigilVisualConfig
extends Resource
## Die Optik des Zeichens und der Kristalle (PRD Boss4_Archivar, Abschnitte 5.4 und 8.2). Alle
## Sheets sind eine Zeile gleich großer Bilder.

@export_group("Zeichen")
## Die Zeichen nebeneinander.
@export var sign_sheet: Texture2D
## Größe eines Zeichens in Pixeln.
@export var sign_size: Vector2i = Vector2i(16, 16)
## Vergrößerung (Einheiten je Pixel).
@export var sign_scale: float = 3.0
## Radius des Lichts hinter dem gezeigten Zeichen.
@export var glow_radius: float = 60.0
## Farbe des Lichts und seiner Strahlen.
@export var glow_color: Color = Color(1.0, 0.85, 0.45, 0.35)
## Anzahl der Strahlen.
@export var ray_count: int = 10

@export_group("Kristall")
## Der stehende Kristall.
@export var idle_sheet: Texture2D
## Der zerbrechende Kristall.
@export var break_sheet: Texture2D
## Größe eines Bildes in Pixeln.
@export var crystal_size: Vector2i = Vector2i(16, 32)
## Vergrößerung (Einheiten je Pixel).
@export var crystal_scale: float = 3.0
## Bilder pro Sekunde.
@export var fps: float = 10.0
## So lange wächst ein Kristall (Millisekunden).
@export var grow_ms: float = 300.0
## Mitte des Zeichens von der Mitte des Kristalls aus.
@export var sign_offset: Vector2 = Vector2(0.0, -80.0)
## Färbung eines getroffenen Kristalls.
@export var hit_color: Color = Color(1.8, 1.8, 1.8)
## So lange leuchtet ein getroffener Kristall (Millisekunden).
@export var hit_ms: float = 120.0

@export_group("Restzeit")
## Radius des Rings um einen Kristall.
@export var ring_radius: float = 70.0
## Breite des Rings.
@export var ring_width: float = 5.0
## Farbe des Rings.
@export var ring_color: Color = Color(1.0, 0.85, 0.45, 0.9)
## Farbe des Rings um den richtigen Kristall, wenn die Lösung eingeblendet ist (Debug).
@export var solution_color: Color = Color(0.3, 1.0, 0.4)

@export_group("Einsturz")
## Kamerawackeln in Pixeln.
@export var shake_px: float = 12.0
## Dauer des Wackelns in Millisekunden.
@export var shake_ms: float = 500.0
## Farbe, in die sich die Arena beim Einsturz hüllt.
@export var blackout_color: Color = Color(0.0, 0.0, 0.0, 0.85)
## Dauer, in der sie wieder hell wird (Millisekunden).
@export var blackout_ms: float = 700.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var sheets: Dictionary[String, Texture2D] = {
		"sign_sheet": sign_sheet, "idle_sheet": idle_sheet, "break_sheet": break_sheet
	}
	for sheet_name in sheets:
		var size := sign_size if sheet_name == "sign_sheet" else crystal_size
		var sheet := sheets[sheet_name]
		if sheet == null:
			problems.append("%s fehlt." % sheet_name)
		elif sheet.get_width() % size.x != 0 or sheet.get_height() != size.y:
			problems.append("%s passt nicht zur Bildgröße." % sheet_name)
	for property_name: String in [
		"sign_scale",
		"glow_radius",
		"crystal_scale",
		"fps",
		"grow_ms",
		"hit_ms",
		"ring_radius",
		"ring_width",
		"blackout_ms"
	]:
		var amount: float = get(property_name)
		problems.append_array(ConfigChecks.find_positive_problems(property_name, amount))
	problems.append_array(ConfigChecks.find_non_negative_problems("shake_px", shake_px))
	problems.append_array(ConfigChecks.find_non_negative_problems("shake_ms", shake_ms))
	if ray_count < 0:
		problems.append("ray_count muss mindestens 0 sein (ist %d)." % ray_count)
	return problems
