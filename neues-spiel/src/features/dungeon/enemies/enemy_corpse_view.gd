class_name EnemyCorpseView
extends Sprite2D
## Die Ansicht einer Leiche (`Corpse` in EnemyController.ts in TheIdle): das Bild des Death-Clips,
## das `EnemyCorpse` gerade zeigt, mit seiner Deckkraft. Die Leiche liegt in einer Ebene unter den
## Lebenden (`corpses_below_living`, in `DungeonEnemies`). Ohne eigene Szene: nur ein `Sprite2D`.
## Ein erlegter Schatz-Goblin bekommt dazu einmal einen goldenen Funkenstoß
## (PRD_Beute_Fortschrittskette 7.4, Werte in `TreasureGoblinSpriteDef`); er hängt an der Leiche,
## folgt aber nicht ihrer Skalierung (`top_level`).

## Die Leiche der Domain.
var corpse: EnemyCorpse = null


func setup(shown_corpse: EnemyCorpse) -> void:
	corpse = shown_corpse
	centered = false
	region_enabled = true
	texture = corpse.sprite.death.sheet
	if corpse.sprite.smooth_filter:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if corpse.sprite is TreasureGoblinSpriteDef:
		add_child(_build_burst(corpse.sprite as TreasureGoblinSpriteDef, corpse.position))
	sync()


## Der Funkenstoß des erlegten Schatz-Goblins: einmal alle Funken zugleich in alle Richtungen.
static func _build_burst(look: TreasureGoblinSpriteDef, burst_position: Vector2) -> CPUParticles2D:
	var burst := CPUParticles2D.new()
	burst.name = "Burst"
	burst.top_level = true
	burst.position = burst_position
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = look.burst_amount
	burst.lifetime = look.burst_lifetime_s
	burst.color = look.burst_color
	burst.scale_amount_min = look.burst_size_px
	burst.scale_amount_max = look.burst_size_px
	burst.initial_velocity_min = look.burst_speed_px
	burst.initial_velocity_max = look.burst_speed_px
	burst.spread = 180.0
	burst.gravity = Vector2.ZERO
	burst.emitting = true
	return burst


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
