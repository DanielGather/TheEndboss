class_name WarlockVisualConfig
extends Resource
## Alle Optik-Werte des Warlock (`WARLOCK_CONFIG` in warlock.config.ts in TheIdle, PRD_Boss_Warlock_
## Sprites): Größe, Anker und Hitbox des Körpers, die Clips (Laufen, Zauber, Treffer, Tod), die
## Lebensleiste und die Farben des Debug-Overlays. Die Optik der Angriffe steht in ihren eigenen
## Configs. Balancing (Schaden, Takt, Tempo) steht in der `WarlockGameplayConfig`. Alle
## Sheets: eine Zeile quadratischer Bilder, die Figur schaut nach rechts (docs/sprites.md);
## Bildnummern sind 1-basiert. Die Startwerte stammen aus der Referenz; nachjustiert wird mit dem
## Debug-Overlay (Action `debug_toggle`). Alle Längen "px" sind Pixel des Sheets (vor der
## Skalierung).

## Wohin der Boss schaut (`boss.facing`).
enum FacingMode {
	## Nach der Bewegungsrichtung, beim Zaubern zur Figur.
	MOVEMENT,
	## Immer zur Figur.
	PLAYER,
}

## Name der Animation des Laufens in den `SpriteFrames` des Körpers.
const CLIP_WALK: StringName = &"walk"
## Name der Animation des Zauberns.
const CLIP_CAST: StringName = &"cast"
## Name der Animation der Treffer-Reaktion.
const CLIP_HURT: StringName = &"hurt"
## Name der Animation des Todes.
const CLIP_DEATH: StringName = &"death"

@export_group("Bild")
## Kantenlänge eines Bildes in allen Sheets (Pixel des Sheets). Referenzwert (frameSize): 100.
@export var frame_size: int = 100

@export_group("Körper")
## Vergrößerung des Boss (ganzzahlig lassen: Pixel-Art). Referenzwert (boss.scale): 5.
@export var scale: float = 5.0
## Körpermitte im Bild: Dort sitzt die Position des Boss. Referenzwert (boss.anchorPx): (50, 46).
@export var anchor_px: Vector2 = Vector2(50.0, 46.0)
## Wohin der Boss schaut. Referenzwert (boss.facing): nach der Bewegung.
@export var facing: FacingMode = FacingMode.MOVEMENT
## Unter dieser Geschwindigkeit (Einheiten pro Sekunde) gilt der Boss als "steht still": Er hält
## dann Laufbild 1 und ändert den Blick nicht mehr. In warlock.behavior.ts stand der Wert fest im
## Code (`STATIONARY_SPEED_EPSILON`): 1.
@export var stationary_speed_threshold: float = 1.0

@export_group("Hitbox")
## Radius des Kollisionskreises (Pixel des Sheets, wird mit `scale` multipliziert): Er gilt für
## Bewegung, Kontaktschaden und Treffer des Feuerballs. Bewusst unabhängig von der sichtbaren Größe.
## Referenzwert (boss.hitbox.radiusPx): 11.
@export var hitbox_radius_px: float = 11.0
## Verschiebung des Kreises gegen die Körpermitte (Pixel des Sheets, wird mit `scale`
## multipliziert; wird beim Spiegeln nicht mitgespiegelt). Referenzwerte (offsetXPx, offsetYPx): 0.
@export var hitbox_offset_px: Vector2 = Vector2.ZERO

@export_group("Animationen")
## Laufen. Referenz: Warlock_Walk.png, Bilder 1-8, 10 fps, Schleife.
@export var walk: SpriteClipDef
## Zauber. Referenz: Warlock_Attack02.png, Bilder 1-6, 12 fps, einmal.
@export var cast: SpriteClipDef
## Treffer-Reaktion. Referenz: Warlock_Hurt.png, Bilder 1-4, 14 fps, einmal.
@export var hurt: SpriteClipDef
## Tod. Die Referenz hat keinen; Annahme:
## Warlock_Death.png, Bilder 1-7 (der Zusammenbruch), 8 fps, einmal, bleibt auf dem letzten Bild.
@export var death: SpriteClipDef

@export_group("Treffer-Reaktion")
## Mindestabstand zwischen zwei Treffer-Reaktionen in Millisekunden. Referenzwert (hurt.cooldownMs):
## 600.
@export var hurt_cooldown_ms: float = 600.0

@export_group("Lebensleiste")
## Die Leiste über dem Boss, unabhängig von Skalierung und Hitbox einstellbar. Referenz
## (healthBar): Breite 70, Höhe 7, offsetY 100, Ecken 4, Hintergrund 0x000000 mit Alpha 0,35,
## Füllung 0xb33a3a.
@export var health_bar: HealthBarConfig

@export_group("Debug")
## Farbe des Kreises des Boss im Overlay. Referenz (DEBUG_COLOR.boss): 0x00ff00 mit Alpha 0,9.
@export var debug_boss_color: Color = Color(0.0, 1.0, 0.0, 0.9)
## Farbe des Kreises der Figur. Referenz (DEBUG_COLOR.player): 0x00ffff mit Alpha 0,9.
@export var debug_player_color: Color = Color(0.0, 1.0, 1.0, 0.9)
## Farbe der Kreise der Arkankugeln. Referenz (DEBUG_COLOR.projectile): 0xffff00 mit Alpha 0,9.
@export var debug_orb_color: Color = Color(1.0, 1.0, 0.0, 0.9)
## Breite der Umrisse in Arena-Einheiten. In warlock.visuals.ts stand sie fest im Code (`width: 2`).
@export var debug_line_width_px: float = 2.0
## Farbe des Rechtecks der Feuerwand.
@export var debug_wall_color: Color = Color(1.0, 0.4, 0.7, 0.9)
## Farbe des überstrichenen Bereichs der Feuerwand im letzten Schritt.
@export var debug_swept_color: Color = Color(1.0, 0.5, 0.0, 0.9)
## Farbe der Rechtecke der Strahlen des Strahlenkreuzes.
@export var debug_beam_color: Color = Color(1.0, 0.2, 0.2, 0.9)
## Farbe des inneren Schutzradius um den Warlock (dort machen die Strahlen keinen Schaden).
@export var debug_safe_radius_color: Color = Color(0.4, 1.0, 0.4, 0.9)

@export_group("Zauber")
## Bild des Zaubers (1-basiert), bei dem die Kugel am hellsten ist und die Arkankugel losfliegt.
## Referenzwert (cast.releaseFrame): 4.
@export var cast_release_frame: int = 4
## Soll die Arkankugel erst am Freisetzungsbild losfliegen? Aus: Sie fliegt gleich beim Beginn des
## Zaubers los. Referenzwert (cast.syncAbilityToReleaseFrame): an.
@export var cast_sync_ability_to_release_frame: bool = true


## Die vier Clips des Körpers unter dem Namen ihrer Animation (für `SpriteFramesBuilder.build`).
func get_body_clips() -> Dictionary[StringName, SpriteClipDef]:
	var clips: Dictionary[StringName, SpriteClipDef] = {}
	clips[CLIP_WALK] = walk
	clips[CLIP_CAST] = cast
	clips[CLIP_HURT] = hurt
	clips[CLIP_DEATH] = death
	return clips


## Wie lange der Zauber dauert, in Millisekunden (Bilder durch fps; `CAST_DURATION_MS` in
## warlock.behavior.ts): Danach geht der Boss vom Zaubern zurück zum Laufen.
func get_cast_duration_ms() -> float:
	return SpriteSheetMath.get_animation_duration_ms(cast.frames.size(), cast.fps)


## Wie lange es vom Beginn des Zaubers bis zum Freisetzungsbild dauert, in Millisekunden (Bilder
## davor durch fps); 0, wenn die Fähigkeit nicht am Freisetzungsbild hängt.
func get_cast_release_delay_ms() -> float:
	if not cast_sync_ability_to_release_frame:
		return 0.0
	var release_index := mini(cast_release_frame, cast.frames.size()) - 1
	return release_index / cast.fps * 1000.0


## Wie lange die Treffer-Reaktion dauert, in Millisekunden (`HURT_DURATION_MS`).
func get_hurt_duration_ms() -> float:
	return SpriteSheetMath.get_animation_duration_ms(hurt.frames.size(), hurt.fps)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if frame_size <= 0:
		problems.append("frame_size muss größer als 0 sein (ist %d)." % frame_size)
		return problems
	problems.append_array(_find_body_problems())
	problems.append_array(_find_clip_problems())
	problems.append_array(_find_other_problems())
	return problems


func _find_body_problems() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(scale) or scale <= 0.0:
		problems.append("scale muss endlich und größer als 0 sein (ist %s)." % scale)
	if not _is_inside_frame(anchor_px):
		problems.append(
			"anchor_px muss im Bild liegen (0 bis %d, ist %s)." % [frame_size, anchor_px]
		)
	if not is_finite(stationary_speed_threshold) or stationary_speed_threshold < 0.0:
		problems.append(
			(
				"stationary_speed_threshold muss endlich und mindestens 0 sein (ist %s)."
				% stationary_speed_threshold
			)
		)
	if not is_finite(hitbox_radius_px) or hitbox_radius_px <= 0.0:
		problems.append(
			"hitbox_radius_px muss endlich und größer als 0 sein (ist %s)." % hitbox_radius_px
		)
	if not hitbox_offset_px.is_finite():
		problems.append("hitbox_offset_px muss endlich sein (ist %s)." % hitbox_offset_px)
	if not is_finite(hurt_cooldown_ms) or hurt_cooldown_ms < 0.0:
		problems.append(
			"hurt_cooldown_ms muss endlich und mindestens 0 sein (ist %s)." % hurt_cooldown_ms
		)
	return problems


func _find_clip_problems() -> Array[String]:
	var problems: Array[String] = []
	var all_clips: Dictionary[StringName, SpriteClipDef] = get_body_clips()
	for clip_name in all_clips:
		var clip := all_clips[clip_name]
		if clip == null:
			problems.append("%s fehlt." % clip_name)
			continue
		for clip_problem in clip.validate(frame_size):
			problems.append("%s: %s" % [clip_name, clip_problem])
	return problems


func _find_other_problems() -> Array[String]:
	var problems: Array[String] = []
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	if not is_finite(debug_line_width_px) or debug_line_width_px <= 0.0:
		problems.append(
			"debug_line_width_px muss endlich und größer als 0 sein (ist %s)." % debug_line_width_px
		)
	if cast != null and (cast_release_frame < 1 or cast_release_frame > cast.frames.size()):
		problems.append(
			(
				"cast_release_frame muss zwischen 1 und %d liegen (Bilder des Zaubers, ist %d)."
				% [cast.frames.size(), cast_release_frame]
			)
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
