class_name ArchivistSealVisualConfig
extends Resource
## Die Optik der Siegel (PRD Boss4_Archivar, Abschnitte 5.7 und 8.2).

## Name des Clips: Siegel ist ganz.
const CLIP_ACTIVE: StringName = &"active"
## Name des Clips: Siegel ist getroffen.
const CLIP_HIT: StringName = &"hit"
## Name des Clips: Siegel bricht.
const CLIP_BROKEN: StringName = &"broken"

@export_group("Siegel")
## Kantenlänge eines Bildes in Pixeln.
@export var frame_size: int = 32
## Vergrößerung (Einheiten je Pixel).
@export var scale: float = 3.0
## Siegel ist ganz.
@export var active: SpriteClipDef
## Siegel ist getroffen.
@export var hit: SpriteClipDef
## Siegel bricht; das letzte Bild bleibt.
@export var broken: SpriteClipDef
## Färbung, solange die Reihenfolge gezeigt wird und es nicht leuchtet.
@export var dim_color: Color = Color(0.4, 0.4, 0.45)
## Färbung des Siegels, das beim Zeigen leuchtet.
@export var lit_color: Color = Color(1.5, 1.4, 1.1)
## So lange bleiben die gebrochenen Siegel am Ende zu sehen (Millisekunden).
@export var linger_ms: float = 800.0

@export_group("Rückschlag")
## Kamerawackeln in Pixeln.
@export var shake_px: float = 6.0
## Dauer des Wackelns in Millisekunden.
@export var shake_ms: float = 200.0

@export_group("Texte")
## Schriftgröße der Ziffern.
@export var number_font_size: int = 64
## Schriftgröße der Restzeit.
@export var time_font_size: int = 40
## Mitte der Restzeit, von der Mitte des Archivars aus.
@export var time_offset: Vector2 = Vector2(0.0, -125.0)
## Größe der Textfelder.
@export var label_size: Vector2 = Vector2(160.0, 90.0)
## Farbe der Texte.
@export var text_color: Color = Color(1.0, 0.9647059, 0.7843137)
## Farbe ihres Umrisses.
@export var outline_color: Color = Color.BLACK
## Breite ihres Umrisses.
@export var outline_size: int = 12


func get_clips() -> Dictionary[StringName, SpriteClipDef]:
	return {CLIP_ACTIVE: active, CLIP_HIT: hit, CLIP_BROKEN: broken}


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var clips := get_clips()
	for clip_name in clips:
		if clips[clip_name] == null:
			problems.append("%s fehlt." % clip_name)
			continue
		for problem in clips[clip_name].validate(frame_size):
			problems.append("%s: %s" % [clip_name, problem])
	problems.append_array(ConfigChecks.find_positive_problems("scale", scale))
	problems.append_array(ConfigChecks.find_non_negative_problems("linger_ms", linger_ms))
	problems.append_array(ConfigChecks.find_non_negative_problems("shake_px", shake_px))
	problems.append_array(ConfigChecks.find_non_negative_problems("shake_ms", shake_ms))
	if mini(number_font_size, time_font_size) < 1:
		problems.append("Die Schriftgrößen müssen mindestens 1 sein.")
	return problems
