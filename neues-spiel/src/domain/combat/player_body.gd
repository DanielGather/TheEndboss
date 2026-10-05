class_name PlayerBody
extends RefCounted
## Die Maße der Spielfigur in der Arena (`getHitbox`, `getMuzzlePosition` und `footY` in
## WizardSprite.ts in TheIdle): Wo ihre Hitbox liegt, wo der Feuerball startet und wo ihre Füße
## sind. Alles aus der `WizardSpriteConfig`, mit der Skalierung malgenommen. `position` ist die
## Körpermitte (der Anker im Bild). Die Hitbox ist unabhängig von der sichtbaren Größe der Figur.


## Der Kollisionskreis der Figur: Radius und Versatz aus der Config. Der Versatz wird nicht
## mitgespiegelt (wie in der Referenz).
static func get_hitbox(position: Vector2, config: WizardSpriteConfig) -> CircleHitbox:
	return CircleHitbox.create(
		position + config.hitbox_offset_px * config.scale, config.hitbox_radius_px * config.scale
	)


## Die Stabspitze: Hier startet der Feuerball. Der x-Versatz wird mit der Blickrichtung gespiegelt.
static func get_muzzle_position(
	position: Vector2, facing: PlayerMovement.Facing, config: WizardSpriteConfig
) -> Vector2:
	var scaled_offset := config.muzzle_offset_px * config.scale
	var facing_sign := PlayerMovement.get_facing_sign(facing)
	return position + Vector2(facing_sign * scaled_offset.x, scaled_offset.y)


## Die Höhe der Füße: Sortierwert für die Tiefe und Lage des Bodenschattens.
static func get_foot_y(position: Vector2, config: WizardSpriteConfig) -> float:
	return position.y + config.foot_offset_px * config.scale
