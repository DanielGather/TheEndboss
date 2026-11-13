class_name ShieldBearerLook
extends Resource
## Die Optik des Schildträgers (PRD Boss3_Seelenhirte, Abschnitte 8.2 und 9.8): der Ritter
## Black Knight_B mit seinen Clips (er schaut immer zur Figur), eine eigene Leiste, der Bodenkreis
## beim Erscheinen, der weiße Bogen mit Funken beim Abfangen, die optionale Wachlinie zum Boss und
## das Ausblenden nach dem Tod. Alle Sheets: eine Zeile quadratischer Bilder, die Figur schaut nach
## rechts; Bildnummern sind 1-basiert, "px" sind Pixel des Sheets. Die Hitbox steht in der
## `ShieldBearerConfig`. Nur Optik.

const CLIP_WALK: StringName = &"walk"
const CLIP_IDLE: StringName = &"idle"
const CLIP_BLOCK: StringName = &"block"
const CLIP_DEATH: StringName = &"death"

@export_group("Körper")
## Kantenlänge eines Bildes in allen Sheets (Pixel des Sheets).
@export var frame_size: int = 100
## Vergrößerung des Ritters.
@export var scale: float = 4.0
## Körpermitte im Bild; dort hängt das Bild an der Position.
@export var anchor_px: Vector2 = Vector2(50.0, 47.0)
## Unter diesem Tempo (Einheiten pro Sekunde) steht er (Clip `idle`).
@export var stationary_speed_threshold: float = 1.0
## Die kleine Lebensleiste über dem Ritter.
@export var health_bar: HealthBarConfig

@export_group("Animationen")
## Laufen (Walk 1–8, Schleife).
@export var walk: SpriteClipDef
## Stehen auf dem Wachpunkt (Idle 1–6, Schleife).
@export var idle: SpriteClipDef
## Abfangen eines Feuerballs (Block 1–4, einmal; Bild 2: Schild blitzt weiß).
@export var block: SpriteClipDef
## Tod (Death 1–4, einmal), danach ausblenden.
@export var death: SpriteClipDef

@export_group("Erscheinen")
## Farbe des Bodenkreises am Rand (Knochenweiß).
@export var spawn_color: Color = Color("ece6d2")
## Radius des Bodenkreises.
@export var spawn_radius: float = 44.0
## Breite seines Rings.
@export var spawn_ring_width: float = 3.0
## Deckkraft seiner Füllfläche (0 bis 1).
@export var spawn_fill_alpha: float = 0.25
## Punkte, aus denen Kreise und Bögen gebaut werden.
@export var circle_points: int = 40
## So lange blendet der Ritter beim Erscheinen ein, in Millisekunden.
@export var fade_in_ms: float = 250.0

@export_group("Abfangen")
## Farbe des Bogens vor dem Schild.
@export var block_arc_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## Radius des Bogens um die Körpermitte.
@export var block_arc_radius: float = 40.0
## Öffnung des Bogens in Grad (zur Figur hin).
@export var block_arc_deg: float = 100.0
## Breite des Bogens.
@export var block_arc_width: float = 4.0
## Wie lange der Bogen steht, in Millisekunden.
@export var block_arc_ms: float = 100.0
## Funken beim Abfangen.
@export var block_spark_amount: int = 8
## Tempo der Funken in Einheiten pro Sekunde.
@export var block_spark_speed: float = 160.0
## Dauer der Funken in Sekunden.
@export var block_spark_s: float = 0.25
## Größe eines Funkens.
@export var block_spark_size: float = 8.0

@export_group("Wachlinie")
## Eine sehr dünne Linie vom Boss zum Ritter, damit man seine Aufgabe versteht?
@export var show_guard_line: bool = false
## Farbe der Wachlinie.
@export var guard_line_color: Color = Color("ece6d2", 0.25)
## Breite der Wachlinie.
@export var guard_line_width: float = 1.5

@export_group("Tod")
## So lange blendet der Ritter nach dem Clip `death` aus, in Millisekunden.
@export var death_fade_ms: float = 400.0


## Alle Clips unter dem Namen ihrer Animation (für `SpriteFramesBuilder.build`).
func get_clips() -> Dictionary[StringName, SpriteClipDef]:
	var clips: Dictionary[StringName, SpriteClipDef] = {}
	clips[CLIP_WALK] = walk
	clips[CLIP_IDLE] = idle
	clips[CLIP_BLOCK] = block
	clips[CLIP_DEATH] = death
	return clips


## Wie lange der Clip `death` dauert, in Millisekunden.
func get_death_duration_ms() -> float:
	return SpriteSheetMath.get_animation_duration_ms(death.frames.size(), death.fps)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if frame_size <= 0:
		problems.append("frame_size muss größer als 0 sein (ist %d)." % frame_size)
		return problems
	var clips := get_clips()
	for clip_name in clips:
		var clip := clips[clip_name]
		if clip == null:
			problems.append("%s fehlt." % clip_name)
			continue
		for clip_problem in clip.validate(frame_size):
			problems.append("%s: %s" % [clip_name, clip_problem])
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	if (
		not anchor_px.is_finite()
		or not Rect2(Vector2.ZERO, Vector2.ONE * frame_size).has_point(anchor_px)
	):
		problems.append("anchor_px muss im Bild liegen (ist %s)." % anchor_px)
	problems.append_array(_find_number_problems())
	return problems


func _find_number_problems() -> Array[String]:
	var problems: Array[String] = []
	var positive_values: Dictionary[String, float] = {
		"scale": scale,
		"spawn_radius": spawn_radius,
		"spawn_ring_width": spawn_ring_width,
		"fade_in_ms": fade_in_ms,
		"block_arc_radius": block_arc_radius,
		"block_arc_deg": block_arc_deg,
		"block_arc_width": block_arc_width,
		"block_arc_ms": block_arc_ms,
		"block_spark_s": block_spark_s,
		"block_spark_size": block_spark_size,
		"guard_line_width": guard_line_width,
		"death_fade_ms": death_fade_ms,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"stationary_speed_threshold": stationary_speed_threshold,
		"block_spark_speed": block_spark_speed,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if not is_finite(spawn_fill_alpha) or spawn_fill_alpha < 0.0 or spawn_fill_alpha > 1.0:
		problems.append(
			"spawn_fill_alpha muss zwischen 0 und 1 liegen (ist %s)." % spawn_fill_alpha
		)
	if block_spark_amount < 0:
		problems.append("block_spark_amount muss mindestens 0 sein (ist %d)." % block_spark_amount)
	if circle_points < 8:
		problems.append("circle_points muss mindestens 8 sein (ist %d)." % circle_points)
	return problems
