class_name WizardSpriteConfig
extends Resource
## Die Werte der Spielfigur "Wizard" (WIZARD_SPRITE_CONFIG in wizard.config.ts): Größe und Anker
## im Bild, Mündungspunkt, Hitbox, die vier Clips, Zauber, Tod und die Farben des Debug-Overlays.
## Sie gilt für Boss-Kampf und Dungeon, damit die Figur an beiden Stellen gleich aussieht. Alle
## Sheets: eine Zeile quadratischer Bilder, die Figur schaut nach rechts (docs/sprites.md).
## Bildnummern sind 1-basiert. Die Startwerte stammen aus der Referenz; nachjustiert wird mit dem
## Debug-Overlay (Action `debug_toggle`). Alle Längen "px" sind Pixel des Sheets (vor `scale`).

@export_group("Bild")
## Kantenlänge eines Bildes in den Sheets (Pixel des Sheets). Referenzwert (frameSize): 100.
@export var frame_size: int = 100
## Vergrößerung der Figur (ganzzahlig lassen: Pixel-Art; wie bei den Gegnern). Referenzwert
## (scale): 3.
@export var scale: float = 3.0

@export_group("Körper")
## Körpermitte im Bild. Die Position der Spiellogik sitzt genau hier. Referenzwert (anchorPx):
## (50, 48).
@export var anchor_px: Vector2 = Vector2(50.0, 48.0)
## Abstand von der Körpermitte zu den Füßen, für die Sortierung nach Tiefe und den Schatten.
## Referenzwert (footOffsetPx): 9.
@export var foot_offset_px: float = 9.0
## Stabspitze relativ zur Körpermitte (x wird beim Spiegeln mitgespiegelt): Hier startet der
## Feuerball. Referenzwert (muzzleOffsetPx): (24, 3).
@export var muzzle_offset_px: Vector2 = Vector2(24.0, 3.0)

@export_group("Verhalten")
## Ab wie vielen Pixeln x-Anteil der Zielrichtung die Blickrichtung beim Schuss wechselt (gegen
## Flackern). Referenzwert (facingDeadzonePx): 4.
@export var facing_deadzone_px: float = 4.0
## Ab dieser Geschwindigkeit (Einheiten pro Sekunde) zählt die Figur auch ohne gehaltene Richtung
## als "läuft". Referenzwert (walkThresholdPxPerSec): 5.
@export var walk_threshold_px_per_s: float = 5.0

@export_group("Animationen")
## Stehen. Referenz: Wizard_Idle.png, Bilder 1-6, 6 fps, Schleife.
@export var idle: SpriteClipDef
## Laufen. Referenz: Wizard_Walk.png, Bilder 1-8, 10 fps, Schleife.
@export var walk: SpriteClipDef
## Zauber (Phase 7b). Referenz: Wizard_Cast.png, nur die Schussphase (Bilder 5-9), 16 fps, einmal.
## Für das volle Ausholen die Bilder 1-9 eintragen, `cast_release_frame` 6 und
## `cast_sync_projectile_to_release_frame` an.
@export var cast: SpriteClipDef
## Tod (Phase 7d). Referenz: Wizard_Death.png, Bilder 1-4, 8 fps, einmal (bleibt auf dem letzten
## Bild liegen).
@export var death: SpriteClipDef

@export_group("Zauber")
## Position in der Liste `cast.frames` (1-basiert), bei der der Feuerball erscheint (1 = sofort).
## Referenzwert (cast.releaseFrame): 1.
@export var cast_release_frame: int = 1
## An: Der Schuss kommt erst beim Bild `cast_release_frame` (verzögert, schwerere Optik); die
## Abklingzeit startet trotzdem beim Befehl. Referenzwert (cast.syncProjectileToReleaseFrame): aus.
@export var cast_sync_projectile_to_release_frame: bool = false

@export_group("Tod")
## So lange vergeht (Millisekunden), bis der Ergebnis-Bildschirm erscheint. Referenzwert
## (death.delayResultScreenMs): 1200.
@export var death_result_delay_ms: int = 1200
## An: Gegner und Geschosse frieren beim Tod ein. Referenzwert (death.freezeWorld): aus.
@export var death_freezes_world: bool = false

@export_group("Hitbox")
## Radius des Kollisionskreises (Pixel des Sheets, wird mit `scale` multipliziert). Bewusst
## unabhängig von der sichtbaren Größe der Figur. Referenzwert (hitbox.radiusPx): 6.
@export var hitbox_radius_px: float = 6.0
## Verschiebung des Kreises gegen die Körpermitte (Pixel des Sheets, wird mit `scale`
## multipliziert; wird beim Spiegeln nicht mitgespiegelt). Referenzwerte (offsetXPx, offsetYPx): 0.
@export var hitbox_offset_px: Vector2 = Vector2.ZERO

@export_group("Debug")
## Startwert für die Anzeige von Hitbox, Körpermitte und Mündungspunkt (Taste H im Debug-Build
## schaltet um). Referenzwert (debug.showHitboxes): aus.
@export var debug_show_hitboxes: bool = false
## Farbe des Hitbox-Kreises. Referenzwert (debug.hitboxColor): 0x00ff66.
@export var debug_hitbox_color: Color = Color8(0x00, 0xff, 0x66)
## Farbe des Punkts auf der Körpermitte. Referenzwert (debug.anchorColor): 0xffffff.
@export var debug_anchor_color: Color = Color8(0xff, 0xff, 0xff)
## Farbe des Punkts auf dem Mündungspunkt. Referenzwert (debug.muzzleColor): 0xff4040.
@export var debug_muzzle_color: Color = Color8(0xff, 0x40, 0x40)
## Radius der beiden Punkte in Arena-Einheiten. In WizardSprite.ts stand er fest im Code
## (DEBUG_MARKER_RADIUS_PX): 3.
@export var debug_marker_radius_px: float = 3.0
## Breite der Linie des Hitbox-Kreises in Arena-Einheiten. In WizardSprite.ts stand sie fest im
## Code (`width: 2`).
@export var debug_line_width_px: float = 2.0


## Der Name der Animation (in den `SpriteFrames`) zu einem Zustand der Figur.
static func get_clip_name(state: PlayerMovement.AnimationState) -> StringName:
	var clip_name: StringName = &""
	match state:
		PlayerMovement.AnimationState.IDLE:
			clip_name = &"idle"
		PlayerMovement.AnimationState.WALK:
			clip_name = &"walk"
		PlayerMovement.AnimationState.CAST:
			clip_name = &"cast"
		PlayerMovement.AnimationState.DEATH:
			clip_name = &"death"
		_:
			assert(false, "Unbekannter Zustand: %d" % state)
	return clip_name


## Die vier Clips unter dem Namen ihrer Animation (für `SpriteFramesBuilder.build`).
func get_clips() -> Dictionary[StringName, SpriteClipDef]:
	var clips: Dictionary[StringName, SpriteClipDef] = {}
	clips[get_clip_name(PlayerMovement.AnimationState.IDLE)] = idle
	clips[get_clip_name(PlayerMovement.AnimationState.WALK)] = walk
	clips[get_clip_name(PlayerMovement.AnimationState.CAST)] = cast
	clips[get_clip_name(PlayerMovement.AnimationState.DEATH)] = death
	return clips


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_figure_problems())
	problems.append_array(_find_clip_problems())
	problems.append_array(_find_behavior_problems())
	return problems


func _find_figure_problems() -> Array[String]:
	var problems: Array[String] = []
	if frame_size <= 0:
		problems.append("frame_size muss größer als 0 sein (ist %d)." % frame_size)
	if not is_finite(scale) or scale <= 0.0:
		problems.append("scale muss endlich und größer als 0 sein (ist %s)." % scale)
	if not _is_inside_frame(anchor_px):
		problems.append(
			"anchor_px muss im Bild liegen (0 bis %d, ist %s)." % [frame_size, anchor_px]
		)
	if not is_finite(foot_offset_px):
		problems.append("foot_offset_px muss endlich sein (ist %s)." % foot_offset_px)
	if not muzzle_offset_px.is_finite():
		problems.append("muzzle_offset_px muss endlich sein (ist %s)." % muzzle_offset_px)
	if not is_finite(hitbox_radius_px) or hitbox_radius_px <= 0.0:
		problems.append(
			"hitbox_radius_px muss endlich und größer als 0 sein (ist %s)." % hitbox_radius_px
		)
	if not hitbox_offset_px.is_finite():
		problems.append("hitbox_offset_px muss endlich sein (ist %s)." % hitbox_offset_px)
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


func _find_behavior_problems() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(facing_deadzone_px) or facing_deadzone_px < 0.0:
		problems.append(
			"facing_deadzone_px muss endlich und mindestens 0 sein (ist %s)." % facing_deadzone_px
		)
	if not is_finite(walk_threshold_px_per_s) or walk_threshold_px_per_s < 0.0:
		problems.append(
			(
				"walk_threshold_px_per_s muss endlich und mindestens 0 sein (ist %s)."
				% walk_threshold_px_per_s
			)
		)
	if cast != null and (cast_release_frame < 1 or cast_release_frame > cast.frames.size()):
		problems.append(
			(
				"cast_release_frame muss zwischen 1 und %d liegen (Bilder des Casts, ist %d)."
				% [cast.frames.size(), cast_release_frame]
			)
		)
	if death_result_delay_ms < 0:
		problems.append(
			"death_result_delay_ms muss mindestens 0 sein (ist %d)." % death_result_delay_ms
		)
	if not is_finite(debug_marker_radius_px) or debug_marker_radius_px <= 0.0:
		problems.append(
			(
				"debug_marker_radius_px muss endlich und größer als 0 sein (ist %s)."
				% debug_marker_radius_px
			)
		)
	if not is_finite(debug_line_width_px) or debug_line_width_px <= 0.0:
		problems.append(
			"debug_line_width_px muss endlich und größer als 0 sein (ist %s)." % debug_line_width_px
		)
	return problems


func _is_inside_frame(point_px: Vector2) -> bool:
	return (
		point_px.is_finite()
		and point_px.x >= 0.0
		and point_px.y >= 0.0
		and point_px.x <= frame_size
		and point_px.y <= frame_size
	)
