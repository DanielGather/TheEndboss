class_name EnemyBody
extends RefCounted
## Die Geometrie eines Gegners aus seiner Sprite-Config (`hitRadiusPx`, `footPointOf` und
## `muzzlePointOf` in EnemyController.ts in TheIdle): Die Position eines Gegners ist die Mitte
## seiner Hitbox; der Fußanker des Bildes liegt um den skalierten Hitbox-Versatz daneben. Werte in
## Pixeln des Sheets werden mit `scale` multipliziert. Reine Funktionen (Regel 5); Treffer bleiben
## Kreis-Mathematik (Regel 10).


## Der Trefferkreis: um die Position, Radius mal Skalierung.
static func get_hitbox(position: Vector2, sprite: EnemySpriteDef) -> CircleHitbox:
	return CircleHitbox.create(position, sprite.hitbox_radius_px * sprite.scale)


## Der Fußanker (dort hängt das Bild): die Position minus den skalierten Hitbox-Versatz.
static func get_foot(position: Vector2, sprite: EnemySpriteDef) -> Vector2:
	return position - sprite.hitbox_offset_px * sprite.scale


## Die Mündung des Schützen: Fuß plus den skalierten Versatz der Config, x mit der Blickrichtung
## gespiegelt.
static func get_muzzle(
	position: Vector2, facing: PlayerMovement.Facing, sprite: RangedSpriteDef
) -> Vector2:
	var offset := sprite.arrow_muzzle_offset_px * sprite.scale
	offset.x *= PlayerMovement.get_facing_sign(facing)
	return get_foot(position, sprite) + offset


## Das Maul des Spuckers: Fuß plus den skalierten Versatz der Config, x mit der Blickrichtung
## gespiegelt.
static func get_mouth(
	position: Vector2, facing: PlayerMovement.Facing, sprite: SpitterSpriteDef
) -> Vector2:
	var offset := sprite.mouth_offset_px * sprite.scale
	offset.x *= PlayerMovement.get_facing_sign(facing)
	return get_foot(position, sprite) + offset


## Der Sortierwert für die Tiefe: die Höhe des Fußes plus den skalierten Fußversatz (beim Magier
## liegt der Anker in der Schädelmitte).
static func get_depth_y(position: Vector2, sprite: EnemySpriteDef) -> float:
	return get_foot(position, sprite).y + sprite.foot_offset_px * sprite.scale
