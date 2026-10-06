class_name EnemyCorpseView
extends Sprite2D
## Die Ansicht einer Leiche (`Corpse` in EnemyController.ts in TheIdle): das Bild des Death-Clips,
## das `EnemyCorpse` gerade zeigt, mit seiner Deckkraft. Die Leiche liegt in einer Ebene unter den
## Lebenden (`corpses_below_living`, in `DungeonEnemies`). Ohne eigene Szene: nur ein `Sprite2D`.

## Die Leiche der Domain.
var corpse: EnemyCorpse = null


func setup(shown_corpse: EnemyCorpse) -> void:
	corpse = shown_corpse
	centered = false
	region_enabled = true
	texture = corpse.sprite.death.sheet
	sync()


## Liest Lage, Blickrichtung, Bild und Deckkraft der Leiche.
func sync() -> void:
	var sprite_def := corpse.sprite
	position = EnemyBody.get_foot(corpse.position, sprite_def)
	offset = -sprite_def.anchor_px
	scale = Vector2(
		sprite_def.scale * PlayerMovement.get_facing_sign(corpse.facing), sprite_def.scale
	)
	var frame_number := sprite_def.death.frames[corpse.get_frame_index()]
	region_rect = Rect2(SpriteSheetMath.get_frame_rect(frame_number, sprite_def.frame_size))
	modulate.a = clampf(corpse.get_alpha(), 0.0, 1.0)
