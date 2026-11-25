class_name ArchivistDarknessVisualConfig
extends Resource
## Die Optik von Dunkelheit, Laternen und Wut-Warnung (PRD Boss4_Archivar, Abschnitte 5.6 und 9).

@export_group("Dunkelheit")
## Farbe der Dunkelheit (ihre Deckkraft steht in den Spielwerten).
@export var darkness_color: Color = Color(0.01, 0.005, 0.03)
## Weicher Rand eines Lichtkreises in Einheiten, nach außen.
@export var soft_edge: float = 16.0
## So lange wird es dunkel (Millisekunden).
@export var fade_ms: float = 1200.0
## Farbe eines leuchtenden Runenfelds außerhalb des Lichts.
@export var rune_hint_color: Color = Color(1.0, 0.8, 0.35)

@export_group("Laternen")
## Bilder der brennenden Laterne.
@export var lit_sheet: Texture2D
## Bild der erloschenen Laterne.
@export var unlit_sheet: Texture2D
## Farbe und Deckkraft, mit der eine erloschene Laterne im Dunkeln glimmt.
@export var glow_color: Color = Color(1.0, 0.75, 0.45, 0.6)
## Größe eines Bildes in Pixeln.
@export var frame_size: Vector2i = Vector2i(16, 32)
## Vergrößerung (Einheiten je Pixel).
@export var scale: float = 3.0
## Bilder pro Sekunde.
@export var fps: float = 8.0
## Ring mit der restlichen Brenndauer.
@export var ring_color: Color = Color(1.0, 0.85, 0.45, 0.8)
## Radius des Rings.
@export var ring_radius: float = 50.0
## Breite des Rings.
@export var ring_width: float = 4.0

@export_group("Wut")
## Farbe des Randes, der vor der Wut dicker wird.
@export var enrage_color: Color = Color(1.0, 0.76, 0.3, 0.75)
## Dicke des Randes in Einheiten, wenn die Wut kommt.
@export var enrage_width: float = 70.0
## Schriftgröße der Restzeit.
@export var enrage_font_size: int = 64
## Farbe der Restzeit.
@export var enrage_text_color: Color = Color(1.0, 0.9647059, 0.7843137)
## Breite ihres Umrisses.
@export var enrage_outline_size: int = 12


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in [
		"soft_edge", "fade_ms", "scale", "fps", "ring_radius", "ring_width", "enrage_width"
	]:
		var amount: float = get(property_name)
		problems.append_array(ConfigChecks.find_positive_problems(property_name, amount))
	for property_name: String in ["lit_sheet", "unlit_sheet"]:
		var sheet: Texture2D = get(property_name)
		if sheet == null:
			problems.append("%s fehlt." % property_name)
		elif sheet.get_height() != frame_size.y or sheet.get_width() % frame_size.x != 0:
			problems.append("%s passt nicht zu frame_size." % property_name)
	if enrage_font_size < 1:
		problems.append("enrage_font_size ist zu klein.")
	return problems
