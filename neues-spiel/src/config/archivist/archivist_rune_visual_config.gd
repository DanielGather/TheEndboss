class_name ArchivistRuneVisualConfig
extends Resource
## Die Optik der Runenfolge (PRD Boss4_Archivar, Abschnitte 8.2 und 9).

## Name des Clips: Feld ist aus.
const CLIP_REST: StringName = &"rest"
## Name des Clips: Feld leuchtet.
const CLIP_GLOW: StringName = &"glow"
## Name des Clips: Feld explodiert und bleibt verbrannt.
const CLIP_EXPLOSION: StringName = &"explosion"

@export_group("Feld")
## Kantenlänge eines Bildes in Pixeln.
@export var frame_size: int = 48
## Feld ist aus.
@export var rest: SpriteClipDef
## Feld leuchtet.
@export var glow: SpriteClipDef
## Feld explodiert; das letzte Bild (verbrannt) bleibt.
@export var explosion: SpriteClipDef

## Deckkraft des Archivars, solange er die Folge zeigt (er verdeckt sonst ein Feld).
@export var boss_alpha_while_showing: float = 0.35

@export_group("Takt-Ring")
## Farbe des Rings.
@export var ring_color: Color = Color.WHITE
## Linienbreite in Einheiten.
@export var ring_width: float = 5.0
## Radius zu Beginn als Anteil der Feldbreite.
@export var ring_start_share: float = 0.7
## Radius am Ende als Anteil der Feldbreite.
@export var ring_end_share: float = 0.2

@export_group("Welle")
## Farbe des Lichtblitzes außerhalb des Rasters.
@export var flash_color: Color = Color(0.9098039, 0.6901961, 0.2901961, 0.45)
## Dauer des Lichtblitzes in Millisekunden.
@export var flash_ms: float = 120.0
## Kamerawackeln in Pixeln.
@export var shake_px: float = 4.0
## Dauer des Wackelns in Millisekunden.
@export var shake_ms: float = 120.0

@export_group("Texte")
## Schriftgröße von „Rückwärts!“.
@export var reverse_font_size: int = 64
## Schriftgröße der Ziffern der Lösung (Debug).
@export var solution_font_size: int = 40
## Farbe der Texte.
@export var text_color: Color = Color(1.0, 0.9647059, 0.7843137)
## Farbe ihres Umrisses.
@export var outline_color: Color = Color.BLACK
## Breite ihres Umrisses.
@export var outline_size: int = 12


func get_clips() -> Dictionary[StringName, SpriteClipDef]:
	return {CLIP_REST: rest, CLIP_GLOW: glow, CLIP_EXPLOSION: explosion}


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
	problems.append_array(ConfigChecks.find_positive_problems("ring_width", ring_width))
	problems.append_array(ConfigChecks.find_positive_problems("ring_start_share", ring_start_share))
	problems.append_array(ConfigChecks.find_positive_problems("flash_ms", flash_ms))
	problems.append_array(ConfigChecks.find_non_negative_problems("ring_end_share", ring_end_share))
	problems.append_array(ConfigChecks.find_non_negative_problems("shake_px", shake_px))
	problems.append_array(ConfigChecks.find_non_negative_problems("shake_ms", shake_ms))
	problems.append_array(
		ConfigChecks.find_range_problems(
			"boss_alpha_while_showing", boss_alpha_while_showing, 0.0, 1.0
		)
	)
	if mini(reverse_font_size, solution_font_size) < 1:
		problems.append("Die Schriftgrößen müssen mindestens 1 sein.")
	return problems
