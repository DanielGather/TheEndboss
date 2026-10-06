class_name MageSpriteDef
extends EnemySpriteDef
## Die Sprites des Magiers "Ghostfire" (`AnimatedMageSpriteDef`, kind "mage", in ghostfire.config.ts
## in TheIdle): zusätzlich zu `EnemySpriteDef` die Cast-Animation in drei Abschnitten und der
## Laser-Strahl. Schaden, Länge, Breite, Dauer, Vorwarnzeit, Abklingzeit, HP, Tempo und Abstand
## bleiben in der `MageEnemyDef`; die Grafik liest nur `laser_length_px` und `laser_width_px`.

## Wie dick der Strahlkörper gezeichnet wird (`beam.bodyThicknessMode`).
enum BodyThicknessMode {
	## Dicke = `beam_thickness_scale` mal die nativen Pixel.
	SCALE,
	## Dicke = `MageEnemyDef.laser_width_px`: Die Grafik zeigt die Schadenszone.
	FIT_HITBOX,
}

@export_group("Cast")
## Vorwarnung: einmal abspielen, das letzte Bild halten (bei kurzer Vorwarnung schneller).
## Referenz: Ghostfire_Cast.png, Bilder 1-3, 8 fps.
@export var cast_windup: SpriteClipDef
## Aktivphase: einmal abspielen, das letzte Bild halten (der Rückstoß bleibt). Referenz:
## Ghostfire_Cast.png, Bilder 4-5, 10 fps.
@export var cast_active: SpriteClipDef
## Nach der Aktivphase: einmal abspielen, dann zurück zum Schweben. Referenz: Ghostfire_Cast.png,
## Bilder 6-7, 10 fps.
@export var cast_recoil: SpriteClipDef

@export_group("Strahl")
## Das Sheet des Strahls (drei Bilder). Referenz: Ghostfire_Beam.png.
@export var beam_texture: Texture2D
## Vergrößerung von Mündungsbogen und Körper-Dicke (Modus `SCALE` nutzt `beam_thickness_scale`).
## Referenzwert (beam.scale): 1.
@export var beam_scale: float = 1.0
## Mündung: Abstand vom Gegnermittelpunkt in Strahlrichtung (Pixel des Sheets, mal `beam_scale`).
## 0 = der Strahl startet wie die Schadenszone der Logik im Gegnermittelpunkt. Referenzwert
## (beam.originRadiusPx): 0.
@export var beam_origin_radius_px: float = 0.0
## Korrektur der Drehung in Grad (das Bild zeigt nach rechts = 0). Referenzwert
## (beam.rotationOffsetDeg): 0.
@export var beam_rotation_offset_deg: float = 0.0
## Ausschnitt des Mündungsbogens im Bild (Pixel, relativ zum jeweiligen Bild); wird nicht gestreckt.
## Referenzwert (beam.arc.sourceRect): (0, 32, 14, 22).
@export var beam_arc_source_rect: Rect2 = Rect2(0.0, 32.0, 14.0, 22.0)
## Drehpunkt im Ausschnitt des Bogens (ab der oberen linken Ecke des Ausschnitts). Referenzwert
## (beam.arc.pivotPx): (8, 10.5).
@export var beam_arc_pivot_px: Vector2 = Vector2(8.0, 10.5)
## Ausschnitt des Strahlkörpers im Bild; wird auf `laser_length_px` gestreckt. Referenzwert
## (beam.body.sourceRect): (14, 41, 86, 3).
@export var beam_body_source_rect: Rect2 = Rect2(14.0, 41.0, 86.0, 3.0)
## Drehpunkt im Ausschnitt des Körpers (ab der oberen linken Ecke des Ausschnitts). Referenzwert
## (beam.body.pivotPx): (0, 1.5).
@export var beam_body_pivot_px: Vector2 = Vector2(0.0, 1.5)
## Abstand von der Mündung zum Beginn des Körpers (Pixel des Sheets, mal `beam_scale`).
## Referenzwert (beam.body.startOffsetPx): 6.
@export var beam_body_start_offset_px: float = 6.0

@export_group("Strahl-Bilder")
## Bild (1-basiert) des Strahl-Sheets für die Vorwarnung. Referenzwert (beam.frames.telegraph): 1.
@export var beam_frame_telegraph: int = 1
## Bild für die Aktivphase. Referenzwert (beam.frames.active): 2.
@export var beam_frame_active: int = 2
## Bild für das Verblassen am Ende. Referenzwert (beam.frames.end): 3.
@export var beam_frame_end: int = 3
## Deckkraft der Vorwarn-Linie, 0 bis 1. Referenzwert (beam.telegraph.alpha): 0.6.
@export_range(0.0, 1.0, 0.01) var beam_telegraph_alpha: float = 0.6
## Den Bogen in der Vorwarnung zeigen? Aus: Er verdeckt sonst den Schädel in der Grundpose.
## Referenzwert (beam.telegraph.showArc): aus.
@export var beam_telegraph_show_arc: bool = false
## Wie lange das Verblassen (Bild `beam_frame_end`) nach der Aktivphase steht, in Millisekunden.
## Referenzwert (beam.endMs): 150.
@export var beam_end_ms: int = 150
## Den Bogen beim Verblassen zeigen? (Das Bild hat nativ keinen Bogen.) Referenzwert
## (beam.endShowArc): aus.
@export var beam_end_show_arc: bool = false
## Dicke des Körpers als Vielfaches der nativen Pixel (nur im Modus `SCALE`). Referenzwert
## (beam.thicknessScale): 1.
@export var beam_thickness_scale: float = 1.0
## Wie die Dicke des Körpers bestimmt wird. Referenzwert (beam.bodyThicknessMode): `FIT_HITBOX`.
@export var beam_body_thickness_mode: BodyThicknessMode = BodyThicknessMode.FIT_HITBOX


func validate() -> Array[String]:
	var problems := super.validate()
	if frame_size <= 0:
		return problems

	problems.append_array(_find_clip_problems("cast_windup", cast_windup))
	problems.append_array(_find_clip_problems("cast_active", cast_active))
	problems.append_array(_find_clip_problems("cast_recoil", cast_recoil))
	problems.append_array(_find_beam_problems())
	return problems


func _find_beam_problems() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("beam_scale", beam_scale))
	problems.append_array(
		ConfigChecks.find_positive_problems("beam_thickness_scale", beam_thickness_scale)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("beam_telegraph_alpha", beam_telegraph_alpha, 0.0, 1.0)
	)
	if beam_end_ms < 0:
		problems.append("beam_end_ms muss mindestens 0 sein (ist %d)." % beam_end_ms)
	if beam_texture == null:
		problems.append("beam_texture fehlt.")
		return problems

	var frame_count := SpriteSheetMath.get_frame_count_in_sheet(
		beam_texture.get_width(), frame_size
	)
	var beam_frames: Dictionary[String, int] = {
		"beam_frame_telegraph": beam_frame_telegraph,
		"beam_frame_active": beam_frame_active,
		"beam_frame_end": beam_frame_end,
	}
	for property_name in beam_frames:
		var frame_number := beam_frames[property_name]
		if frame_number < 1 or frame_number > frame_count:
			problems.append(
				(
					"%s (%d) liegt nicht im Sheet des Strahls (1 bis %d)."
					% [property_name, frame_number, frame_count]
				)
			)

	var frame_rect := Rect2(0.0, 0.0, float(frame_size), float(frame_size))
	var source_rects: Dictionary[String, Rect2] = {
		"beam_arc_source_rect": beam_arc_source_rect,
		"beam_body_source_rect": beam_body_source_rect,
	}
	for property_name in source_rects:
		var source_rect := source_rects[property_name]
		if source_rect.size.x <= 0.0 or source_rect.size.y <= 0.0:
			problems.append("%s hat keine Fläche." % property_name)
		elif not frame_rect.encloses(source_rect):
			problems.append("%s liegt nicht im Bild des Strahls." % property_name)
	return problems
