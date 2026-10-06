class_name RangedSpriteDef
extends EnemySpriteDef
## Die Sprites des Schützen (`AnimatedRangedSpriteDef`, kind "ranged", in skeleton-archer.config.ts
## in TheIdle): zusätzlich zu `EnemySpriteDef` der Angriffs-Clip, der Zeitpunkt des Schusses und der
## Pfeil. Schaden, HP, Tempo, Abstand, Abklingzeit und Pfeil-Geschwindigkeit bleiben in der
## `RangedEnemyDef`.

## Worauf der Pfeil zielt (`attack.aimAt`).
enum AimTime {
	## Die Position der Figur beim Abschuss.
	RELEASE,
	## Die Position der Figur beim Beginn der Animation.
	START,
}

@export_group("Angriff")
## Der Schuss, einmal. Referenz: Archer_Attack.png, Bilder 1-9, 12 fps.
@export var attack: SpriteClipDef
## Bild des Angriffs-Clips (1-basiert, Position in `attack.frames`), bei dem der Pfeil entsteht.
## Referenzwert (attack.releaseFrame): 7.
@export var release_frame: int = 7
## An: Der Pfeil entsteht erst bei `release_frame`. Aus: sofort beim Auslösen (altes Timing), die
## Animation läuft nur parallel. Referenzwert (attack.syncArrowToReleaseFrame): an.
@export var sync_arrow_to_release_frame: bool = true
## Worauf der Pfeil zielt. Referenzwert (attack.aimAt): `RELEASE`.
@export var aim_at: AimTime = AimTime.RELEASE
## Der Gegner steht während des Schusses still. Referenzwert (attack.stopMovement): an.
@export var stop_movement_while_attacking: bool = true

@export_group("Pfeil")
## Das Standbild des Pfeils (kein Sheet). Referenz: Archer_Arrow.png.
@export var arrow_texture: Texture2D
## Ausschnitt im Bild in Pixeln; der Drehpunkt des Pfeils ist die Mitte dieses Ausschnitts.
## Referenzwert (arrow.sourceRect): (41, 47, 20, 7).
@export var arrow_source_rect: Rect2 = Rect2(41.0, 47.0, 20.0, 7.0)
## Vergrößerung des Pfeils. Referenzwert (arrow.scale): 3.
@export var arrow_scale: float = 3.0
## Startpunkt des Pfeils relativ zum Fußanker in Pixeln des Sheets; x wird beim Spiegeln
## mitgespiegelt. Referenzwert (arrow.muzzleOffsetPx): (10, -8).
@export var arrow_muzzle_offset_px: Vector2 = Vector2(10.0, -8.0)
## Korrektur der Drehung in Grad (das Bild zeigt nach rechts = 0). Referenzwert
## (arrow.rotationOffsetDeg): 0.
@export var arrow_rotation_offset_deg: float = 0.0
## Radius der Pfeil-Hitbox in Pixeln des Sheets (wird mit `arrow_scale` multipliziert). In der
## Referenz konnte der Wert fehlen (`null` = der alte Wert aus arrowProjectile.visuals.ts); hier
## steht er immer. Referenzwert (arrow.hitbox.radiusPx): 4.
@export var arrow_hitbox_radius_px: float = 4.0


func validate() -> Array[String]:
	var problems := super.validate()
	if frame_size <= 0:
		return problems

	problems.append_array(_find_clip_problems("attack", attack))
	if attack != null and (release_frame < 1 or release_frame > attack.frames.size()):
		problems.append(
			(
				"release_frame (%d) liegt nicht im Angriffs-Clip (1 bis %d)."
				% [release_frame, attack.frames.size()]
			)
		)
	problems.append_array(_find_arrow_problems())
	return problems


func _find_arrow_problems() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("arrow_scale", arrow_scale))
	problems.append_array(
		ConfigChecks.find_positive_problems("arrow_hitbox_radius_px", arrow_hitbox_radius_px)
	)
	if arrow_texture == null:
		problems.append("arrow_texture fehlt.")
		return problems

	var texture_rect := Rect2(Vector2.ZERO, arrow_texture.get_size())
	if arrow_source_rect.size.x <= 0.0 or arrow_source_rect.size.y <= 0.0:
		problems.append("arrow_source_rect hat keine Fläche.")
	elif not texture_rect.encloses(arrow_source_rect):
		problems.append("arrow_source_rect liegt nicht im Bild des Pfeils.")
	return problems
