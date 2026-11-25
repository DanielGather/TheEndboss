class_name ArchivistVisualConfig
extends Resource
## Die Optik des Archivars (PRD Boss4_Archivar, Abschnitt 8.1): Größe, Anker, Mündung, Clips,
## Lebensleiste und Debug-Farben. Alle Sheets: eine Zeile quadratischer Bilder, die Figur schaut
## nach rechts (docs/sprites.md); Bildnummern sind 1-basiert. „px“ sind Pixel des Sheets. Die
## Hitbox steht in der `ArchivistGameplayConfig`.

## Name des Clips: Schweben (Idle 1–6).
const CLIP_IDLE: StringName = &"idle"
## Name des Clips: Gleiten (Walk 1–8).
const CLIP_WALK: StringName = &"walk"
## Name des Clips: Runengeschoss und Arena-Schlag (Attack01 1–10).
const CLIP_ATTACK01: StringName = &"attack01"
## Name des Clips: Buch gehoben und gehalten (Attack01 Bild 4).
const CLIP_RUNE_HOLD: StringName = &"rune_hold"
## Name des Clips: Buch über den Kopf (Attack02 1–5).
const CLIP_ATTACK02: StringName = &"attack02"
## Name des Clips: Buch gehalten (Attack02 6–9, Schleife).
const CLIP_CHANNEL: StringName = &"channel"
## Name des Clips: Buch zurück (Attack02 10–12).
const CLIP_ATTACK02_END: StringName = &"attack02_end"
## Name des Clips: Spiegelschild baut sich auf (Attack03 1–4).
const CLIP_SHIELD_UP: StringName = &"shield_up"
## Name des Clips: Spiegelschild steht (Attack03 5–8, Schleife).
const CLIP_SHIELD_LOOP: StringName = &"shield_loop"
## Name des Clips: Treffer (Hurt 1–4).
const CLIP_HURT: StringName = &"hurt"
## Name des Clips: Tod (Death 1–10), bleibt auf dem letzten Bild.
const CLIP_DEATH: StringName = &"death"

@export_group("Bild")
## Kantenlänge eines Bildes in allen Sheets (Pixel des Sheets).
@export var frame_size: int = 100

@export_group("Körper")
## Vergrößerung des Körpers.
@export var scale: float = 3.0
## Körpermitte im Bild; dort hängt das Bild an der Position.
@export var anchor_px: Vector2 = Vector2(50.0, 40.0)
## Mündung des Runengeschosses vom Anker aus (Blick nach rechts; wird mitgespiegelt).
@export var muzzle_px: Vector2 = Vector2(18.0, -5.0)
## Das Zeichen über dem Kopf vom Anker aus (Blick nach rechts; wird mitgespiegelt).
@export var sigil_px: Vector2 = Vector2(5.0, -44.0)
## Unter diesem Tempo (Einheiten pro Sekunde) steht der Boss.
@export var stationary_speed_threshold: float = 1.0

@export_group("Animationen")
## Schweben (Idle 1–6).
@export var idle: SpriteClipDef
## Gleiten (Walk 1–8).
@export var walk: SpriteClipDef
## Runengeschoss und Arena-Schlag (Attack01 1–10).
@export var attack01: SpriteClipDef
## Buch gehoben und gehalten (Attack01 Bild 4).
@export var rune_hold: SpriteClipDef
## Buch über den Kopf (Attack02 1–5).
@export var attack02: SpriteClipDef
## Buch gehalten (Attack02 6–9, Schleife).
@export var channel: SpriteClipDef
## Buch zurück (Attack02 10–12).
@export var attack02_end: SpriteClipDef
## Spiegelschild baut sich auf (Attack03 1–4).
@export var shield_up: SpriteClipDef
## Spiegelschild steht (Attack03 5–8, Schleife).
@export var shield_loop: SpriteClipDef
## Treffer (Hurt 1–4).
@export var hurt: SpriteClipDef
## Tod (Death 1–10), bleibt auf dem letzten Bild.
@export var death: SpriteClipDef
## Bild des Wurfs (1-basiert), bei dem das Runengeschoss das Buch verlässt.
@export var attack01_release_frame: int = 7

@export_group("Treffer-Reaktion")
## Mindestabstand zwischen zwei Treffer-Reaktionen in Millisekunden.
@export var hurt_cooldown_ms: float = 600.0

@export_group("Lebensleiste")
## Größe, Lage und Farben der Lebensleiste über dem Boss.
@export var health_bar: HealthBarConfig

@export_group("Debug")
## Farbe des Hitbox-Kreises im Debug-Overlay.
@export var debug_boss_color: Color = Color(0.0, 1.0, 0.0, 0.9)
## Linienbreite des Debug-Overlays.
@export var debug_line_width_px: float = 2.0


## Alle Clips unter dem Namen ihrer Animation (für `SpriteFramesBuilder.build`).
func get_body_clips() -> Dictionary[StringName, SpriteClipDef]:
	return {
		CLIP_IDLE: idle,
		CLIP_WALK: walk,
		CLIP_ATTACK01: attack01,
		CLIP_RUNE_HOLD: rune_hold,
		CLIP_ATTACK02: attack02,
		CLIP_CHANNEL: channel,
		CLIP_ATTACK02_END: attack02_end,
		CLIP_SHIELD_UP: shield_up,
		CLIP_SHIELD_LOOP: shield_loop,
		CLIP_HURT: hurt,
		CLIP_DEATH: death,
	}


## Wie lange der Wurf dauert, in Millisekunden.
func get_attack_duration_ms() -> float:
	return SpriteSheetMath.get_animation_duration_ms(attack01.frames.size(), attack01.fps)


## Vom Beginn des Wurfs bis zum Abschuss, in Millisekunden.
func get_attack_release_delay_ms() -> float:
	return (attack01_release_frame - 1) / attack01.fps * 1000.0


## Wie lange die Treffer-Reaktion dauert, in Millisekunden.
func get_hurt_duration_ms() -> float:
	return SpriteSheetMath.get_animation_duration_ms(hurt.frames.size(), hurt.fps)


## Die Mündung vom Anker aus in Arena-Einheiten, mit dem Blick gespiegelt.
func get_muzzle_offset(facing_right: bool) -> Vector2:
	return Vector2(muzzle_px.x * (1.0 if facing_right else -1.0), muzzle_px.y) * scale


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if frame_size <= 0:
		problems.append("frame_size muss größer als 0 sein (ist %d)." % frame_size)
		return problems
	problems.append_array(ConfigChecks.find_positive_problems("scale", scale))
	problems.append_array(
		ConfigChecks.find_positive_problems("debug_line_width_px", debug_line_width_px)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("hurt_cooldown_ms", hurt_cooldown_ms)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"stationary_speed_threshold", stationary_speed_threshold
		)
	)
	if not Rect2(Vector2.ZERO, Vector2.ONE * frame_size).has_point(anchor_px):
		problems.append("anchor_px muss im Bild liegen (ist %s)." % anchor_px)
	if not muzzle_px.is_finite() or not sigil_px.is_finite():
		problems.append("muzzle_px und sigil_px müssen endlich sein.")
	problems.append_array(_find_clip_problems())
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	return problems


func _find_clip_problems() -> Array[String]:
	var problems: Array[String] = []
	var clips := get_body_clips()
	for clip_name in clips:
		if clips[clip_name] == null:
			problems.append("%s fehlt." % clip_name)
			continue
		for problem in clips[clip_name].validate(frame_size):
			problems.append("%s: %s" % [clip_name, problem])
	if attack01 != null and not attack01.frames.has(attack01_release_frame):
		problems.append(
			"attack01_release_frame liegt nicht im Wurf (ist %d)." % attack01_release_frame
		)
	return problems
