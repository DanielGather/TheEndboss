class_name FireballSpriteConfig
extends Resource
## Das Aussehen des Feuerballs (WIZARD_FIREBALL_CONFIG in wizardFireball.config.ts in TheIdle): Flug
## und Einschlag aus `Wizard_Fireball.png`. Nur Optik: Geschwindigkeit, Abklingzeit und
## Trefferradius stehen in der `FireballConfig` (Regel 8: die Hitbox ist unabhängig vom Sprite),
## Schaden, Krit und Abklingzeit-Verringerung in den Charakterwerten (Regel 9). Das Sheet hat 7
## Bilder (docs/sprites.md): 1 bis 4 sind der Flug (Kopf rechts, Schweif links, Flackern), 5 bis 7
## der Einschlag (ein Kreis wächst). Bildnummern sind 1-basiert. Alle Längen "px" sind Pixel des
## Sheets (vor der Skalierung).

## Der Name des Clips für den Flug in den `SpriteFrames`.
const FLIGHT_CLIP_NAME: StringName = &"flight"
## Der Name des Clips für den Einschlag in den `SpriteFrames`.
const IMPACT_CLIP_NAME: StringName = &"impact"

@export_group("Darstellung")
## Zeigt den Feuerball aus Godot-Effekten (`effect_look`) statt aus dem Sprite? Aus = das Sprite
## wie bisher (es bleibt vollständig erhalten).
@export var use_effect_look: bool = false
## Die Darstellung aus Effekten (Kern, Glühen, Funkenspur, Einschlag); nötig mit `use_effect_look`.
@export var effect_look: FireballEffectLookConfig

@export_group("Bild")
## Kantenlänge eines Bildes im Sheet. Referenzwert (frameSize): 100.
@export var frame_size: int = 100
## Flugkopf im Bild: Drehpunkt für alle 7 Bilder. Der Feuerball sitzt mit diesem Punkt an seiner
## Position. Referenzwert (pivotPx): (55, 51).
@export var pivot_px: Vector2 = Vector2(55.0, 51.0)

@export_group("Flug")
## Der Flug: Bilder 1 bis 4, in einer Schleife. Referenz: Wizard_Fireball.png, Bilder 1-4, 12 fps.
@export var flight: SpriteClipDef
## Vergrößerung der Flugphase (zu groß: 2, ein bewusster Bruch der Pixelgröße). Referenzwert
## (flight.scale): 3.
@export var flight_scale: float = 3.0
## Korrektur der Drehung in Grad (das Bild zeigt nach rechts = 0). Gedreht wird in Flugrichtung,
## nie gespiegelt: Der Schweif zeigt immer nach hinten. Referenzwert (flight.rotationOffsetDeg): 0.
@export var flight_rotation_offset_deg: float = 0.0

@export_group("Einschlag")
## Der Einschlag: Bilder 5 bis 7, einmal, am Treffer und am Bahnende. Referenz:
## Wizard_Fireball.png, Bilder 5-7, 14 fps.
@export var impact: SpriteClipDef
## Vergrößerung des Einschlags. Referenzwert (impact.scale): 3.
@export var impact_scale: float = 3.0
## Obergrenze gleichzeitiger Einschläge (Leistung); der älteste wird entfernt. Referenzwert
## (impact.maxConcurrent): 40.
@export var impact_max_concurrent: int = 40

@export_group("Runen-Bahnen")
## Wie Abpraller und Zielsuche am Geschoss aussehen (Funke am Abprallpunkt, gebogener Schweif, PRD
## Kettenblitz/Pulsschlag 7); leer = nichts davon zu sehen.
@export var course_look: ProjectileCourseLook

@export_group("Debug")
## Farbe des Trefferkreises des Feuerballs (Action `debug_toggle`, nur im Debug-Build). Referenzwert
## (debug.hitboxColor): 0xffa500.
@export var debug_hitbox_color: Color = Color8(0xff, 0xa5, 0x00)
## Breite der Linie des Trefferkreises in Arena-Einheiten. In wizardFireball.visuals.ts stand sie
## fest im Code (`width: 2`).
@export var debug_line_width_px: float = 2.0


## Die beiden Clips unter dem Namen ihrer Animation (für `SpriteFramesBuilder.build`).
func get_clips() -> Dictionary[StringName, SpriteClipDef]:
	var clips: Dictionary[StringName, SpriteClipDef] = {}
	clips[FLIGHT_CLIP_NAME] = flight
	clips[IMPACT_CLIP_NAME] = impact
	return clips


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_image_problems())
	problems.append_array(_find_clip_problems())
	problems.append_array(_find_display_problems())
	if use_effect_look and effect_look == null:
		problems.append("effect_look fehlt (nötig mit use_effect_look).")
	if effect_look != null:
		for look_problem in effect_look.validate():
			problems.append("effect_look: %s" % look_problem)
	if course_look != null:
		for course_problem in course_look.validate():
			problems.append("course_look: %s" % course_problem)
	return problems


func _find_image_problems() -> Array[String]:
	var problems: Array[String] = []
	if frame_size <= 0:
		problems.append("frame_size muss größer als 0 sein (ist %d)." % frame_size)
	var is_pivot_inside_frame := (
		pivot_px.is_finite()
		and pivot_px.x >= 0.0
		and pivot_px.y >= 0.0
		and pivot_px.x <= frame_size
		and pivot_px.y <= frame_size
	)
	if not is_pivot_inside_frame:
		problems.append("pivot_px muss im Bild liegen (0 bis %d, ist %s)." % [frame_size, pivot_px])
	return problems


func _find_clip_problems() -> Array[String]:
	var problems: Array[String] = []
	var clips := get_clips()
	for clip_name in clips:
		var clip := clips[clip_name]
		if clip == null:
			problems.append("%s fehlt." % clip_name)
			continue
		for clip_problem in clip.validate(frame_size):
			problems.append("%s: %s" % [clip_name, clip_problem])
	return problems


func _find_display_problems() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(flight_scale) or flight_scale <= 0.0:
		problems.append("flight_scale muss endlich und größer als 0 sein (ist %s)." % flight_scale)
	if not is_finite(flight_rotation_offset_deg):
		problems.append(
			"flight_rotation_offset_deg muss endlich sein (ist %s)." % flight_rotation_offset_deg
		)
	if not is_finite(impact_scale) or impact_scale <= 0.0:
		problems.append("impact_scale muss endlich und größer als 0 sein (ist %s)." % impact_scale)
	if impact_max_concurrent < 1:
		problems.append(
			"impact_max_concurrent muss mindestens 1 sein (ist %d)." % impact_max_concurrent
		)
	if not is_finite(debug_line_width_px) or debug_line_width_px <= 0.0:
		problems.append(
			"debug_line_width_px muss endlich und größer als 0 sein (ist %s)." % debug_line_width_px
		)
	return problems
