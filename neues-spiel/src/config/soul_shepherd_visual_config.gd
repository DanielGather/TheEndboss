class_name SoulShepherdVisualConfig
extends Resource
## Die Optik des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitte 8.1 und 9): Größe, Anker und
## Mündung des Körpers (Demoness_A, Kapuzenfigur mit Sense), seine Clips, die Lebensleiste, die
## Optik der Effekte und die Farben des Debug-Overlays. Alle Sheets: eine Zeile quadratischer
## Bilder, die Figur schaut nach rechts (docs/sprites.md); Bildnummern sind 1-basiert. Alle Längen
## "px" sind Pixel des Sheets (vor der Skalierung). Die Hitbox steht in der
## `SoulShepherdGameplayConfig`.

## Name der Animation im Stand.
const CLIP_IDLE: StringName = &"idle"
## Name der Animation des Laufens.
const CLIP_WALK: StringName = &"walk"
## Name der Animation des Wurfs (Knochenspeer).
const CLIP_THROW: StringName = &"throw"
## Name der Animation des Zauberns (Knochengefängnis, Opferseele, Seelenflut, Schildträger).
const CLIP_CAST: StringName = &"cast"
## Name der gehaltenen Sense (Seelenernte, Berserker).
const CLIP_CHANNEL: StringName = &"channel"
## Name des Verschwindens beim Teleport.
const CLIP_TELEPORT_OUT: StringName = &"teleport_out"
## Name des Auftauchens beim Teleport.
const CLIP_TELEPORT_IN: StringName = &"teleport_in"
## Name der Treffer-Reaktion.
const CLIP_HURT: StringName = &"hurt"
## Name des Todes.
const CLIP_DEATH: StringName = &"death"

@export_group("Bild")
## Kantenlänge eines Bildes in allen Sheets (Pixel des Sheets).
@export var frame_size: int = 100

@export_group("Körper")
## Vergrößerung des Körpers.
@export var scale: float = 5.0
## Körpermitte im Bild (ohne Sense); dort hängt das Bild an der Position.
@export var anchor_px: Vector2 = Vector2(50.0, 45.0)
## Mündung des Knochenspeers vom Anker aus (Spitze des Hiebbogens in Attack01 Bild 6, beim Blick
## nach rechts; wird mitgespiegelt).
@export var muzzle_px: Vector2 = Vector2(30.0, 8.0)
## Unter diesem Tempo (Einheiten pro Sekunde) steht der Boss (Clip `idle`, Blick bleibt).
@export var stationary_speed_threshold: float = 1.0

@export_group("Animationen")
## Stehen, leichtes Atmen (Idle 1–6).
@export var idle: SpriteClipDef
## Laufzyklus (Walk 1–8).
@export var walk: SpriteClipDef
## Wurf des Knochenspeers (Attack01 1–9).
@export var throw: SpriteClipDef
## Bild des Wurfs (1-basiert), bei dem der Speer die Hand verlässt.
@export var throw_release_frame: int = 6
## Zauber (Attack02 1–15).
@export var cast: SpriteClipDef
## Bild des Zaubers (1-basiert), bei dem die Wirkung beginnt.
@export var cast_release_frame: int = 12
## Sense über dem Kopf gehalten (Attack02 9–11, Schleife).
@export var channel: SpriteClipDef
## Duckt sich weg, fast unsichtbar (Attack03 3–8).
@export var teleport_out: SpriteClipDef
## Taucht mit großem Hieb auf (Attack03 9–11).
@export var teleport_in: SpriteClipDef
## Treffer-Reaktion (Hurt 1–4, Bild 2 rot umrandet).
@export var hurt: SpriteClipDef
## Tod (Death 1–4), bleibt auf dem letzten Bild.
@export var death: SpriteClipDef

@export_group("Treffer-Reaktion")
## Mindestabstand zwischen zwei Treffer-Reaktionen in Millisekunden.
@export var hurt_cooldown_ms: float = 600.0

@export_group("Lebensleiste")
## Größe, Lage und Farben der Lebensleiste über dem Boss.
@export var health_bar: HealthBarConfig

@export_group("Effekte")
## Optik des Grabfelds.
@export var grave_field_look: GraveFieldLook
## Optik der Opferseele (Körper, Leiste, Ruf-Linie, Tod, Ankunft).
@export var soul_look: SoulLook
## Optik des Portals der Opferseele.
@export var portal_look: SoulPortalLook
## Optik von Seelenhunger und Seelenbrand.
@export var status_look: StatusLook
## Optik der Seelenernte (Teleport, Immun, Zauberleiste, Arena, Erschöpft).
@export var harvest_look: HarvestLook
## Optik der Seelenanker und ihrer Bänder.
@export var anchor_look: AnchorLook
## Optik des Knochengefängnisses (Ansage, Käfig, Zünder, Einschlag).
@export var cage_look: CageLook
## Optik des Schildträgers (Clips des Ritters, Erscheinen, Abfangen, Tod).
@export var shield_bearer_look: ShieldBearerLook

@export_group("Debug")
## Farbe des Hitbox-Kreises im Debug-Overlay.
@export var debug_boss_color: Color = Color(0.0, 1.0, 0.0, 0.9)
## Farbe der Grabfelder im Debug-Overlay.
@export var debug_zone_color: Color = Color(1.0, 0.23, 0.42, 0.9)
## Farbe der Ziele (Seelen, Anker, Käfig, Schildträger) im Debug-Overlay.
@export var debug_target_color: Color = Color(1.0, 0.85, 0.2, 0.9)
## Farbe des Sprengradius und der Wachpunkte im Debug-Overlay.
@export var debug_marker_color: Color = Color(0.4, 0.8, 1.0, 0.9)
## Linienbreite des Debug-Overlays.
@export var debug_line_width_px: float = 2.0


## Alle Clips des Körpers unter dem Namen ihrer Animation (für `SpriteFramesBuilder.build`).
func get_body_clips() -> Dictionary[StringName, SpriteClipDef]:
	var clips: Dictionary[StringName, SpriteClipDef] = {}
	clips[CLIP_IDLE] = idle
	clips[CLIP_WALK] = walk
	clips[CLIP_THROW] = throw
	clips[CLIP_CAST] = cast
	clips[CLIP_CHANNEL] = channel
	clips[CLIP_TELEPORT_OUT] = teleport_out
	clips[CLIP_TELEPORT_IN] = teleport_in
	clips[CLIP_HURT] = hurt
	clips[CLIP_DEATH] = death
	return clips


## Wie lange der Wurf dauert, in Millisekunden (Bilder durch fps).
func get_throw_duration_ms() -> float:
	return SpriteSheetMath.get_animation_duration_ms(throw.frames.size(), throw.fps)


## Vom Beginn des Wurfs bis zum Bild, bei dem der Speer die Hand verlässt, in Millisekunden.
func get_throw_release_delay_ms() -> float:
	return (throw_release_frame - 1) / throw.fps * 1000.0


## Wie lange der Zauber dauert, in Millisekunden.
func get_cast_duration_ms() -> float:
	return SpriteSheetMath.get_animation_duration_ms(cast.frames.size(), cast.fps)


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
	problems.append_array(_find_body_problems())
	problems.append_array(_find_clip_problems())
	problems.append_array(_find_part_problems())
	return problems


func _find_body_problems() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(scale) or scale <= 0.0:
		problems.append("scale muss endlich und größer als 0 sein (ist %s)." % scale)
	var inside := Rect2(Vector2.ZERO, Vector2.ONE * frame_size)
	if not anchor_px.is_finite() or not inside.has_point(anchor_px):
		problems.append("anchor_px muss im Bild liegen (ist %s)." % anchor_px)
	if not muzzle_px.is_finite():
		problems.append("muzzle_px muss endlich sein (ist %s)." % muzzle_px)
	var non_negative_values: Dictionary[String, float] = {
		"stationary_speed_threshold": stationary_speed_threshold,
		"hurt_cooldown_ms": hurt_cooldown_ms,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if not is_finite(debug_line_width_px) or debug_line_width_px <= 0.0:
		problems.append(
			"debug_line_width_px muss endlich und größer als 0 sein (ist %s)." % debug_line_width_px
		)
	return problems


func _find_clip_problems() -> Array[String]:
	var problems: Array[String] = []
	var all_clips := get_body_clips()
	for clip_name in all_clips:
		var clip := all_clips[clip_name]
		if clip == null:
			problems.append("%s fehlt." % clip_name)
			continue
		for clip_problem in clip.validate(frame_size):
			problems.append("%s: %s" % [clip_name, clip_problem])
	if throw != null and (throw_release_frame < 1 or throw_release_frame > throw.frames.size()):
		problems.append(
			(
				"throw_release_frame muss zwischen 1 und %d liegen (ist %d)."
				% [throw.frames.size(), throw_release_frame]
			)
		)
	if cast != null and (cast_release_frame < 1 or cast_release_frame > cast.frames.size()):
		problems.append(
			(
				"cast_release_frame muss zwischen 1 und %d liegen (ist %d)."
				% [cast.frames.size(), cast_release_frame]
			)
		)
	return problems


func _find_part_problems() -> Array[String]:
	var problems: Array[String] = []
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	var looks: Dictionary[String, Resource] = {
		"grave_field_look": grave_field_look,
		"soul_look": soul_look,
		"portal_look": portal_look,
		"status_look": status_look,
		"harvest_look": harvest_look,
		"anchor_look": anchor_look,
		"cage_look": cage_look,
		"shield_bearer_look": shield_bearer_look,
	}
	for look_name in looks:
		var look := looks[look_name]
		if look == null:
			problems.append("%s fehlt." % look_name)
			continue
		var look_problems: Array[String] = look.call(&"validate")
		for problem in look_problems:
			problems.append("%s: %s" % [look_name, problem])
	return problems
