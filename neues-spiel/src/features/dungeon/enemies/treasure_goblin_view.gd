class_name TreasureGoblinView
extends EnemyView
## Die Ansicht des Schatz-Goblins (`treasure_goblin.tscn`, PRD_Beute_Fortschrittskette 7.2 und 7.3):
## `idle` beim Spotten, `walk` auf der Flucht, eine goldene Funkenspur hinter ihm (sie bleibt in der
## Welt liegen) und ein pulsierender Glanz unter ihm. Beim Entkommen blitzt er golden auf und
## verblasst. Alle Werte aus `TreasureGoblinSpriteDef`.

@onready var _trail: CPUParticles2D = %Trail
@onready var _glow: Sprite2D = %Glow


func _ready() -> void:
	var look := _get_look()
	_glow.texture = GlowTexture.build(look.glow_color)
	_glow.scale = Vector2.ONE * GlowTexture.get_scale_for_radius(look.glow_radius_px)
	_trail.amount = look.trail_amount
	_trail.lifetime = look.trail_lifetime_s
	_trail.color = look.trail_color
	_trail.scale_amount_min = look.trail_size_px
	_trail.scale_amount_max = look.trail_size_px
	_trail.initial_velocity_min = look.trail_speed_px
	_trail.initial_velocity_max = look.trail_speed_px
	super._ready()


func sync() -> void:
	super.sync()
	var goblin := enemy as TreasureGoblinDungeonEnemy
	var look := _get_look()
	var wave := (sin(goblin.get_age_ms() / look.glow_pulse_period_ms * TAU) + 1.0) / 2.0
	_glow.modulate.a = lerpf(look.glow_min_strength, 1.0, wave)
	var escape := goblin.get_escape_progress()
	var flash := Color.WHITE.lerp(look.escape_flash_color, escape)
	flash.a = 1.0 - escape
	modulate = flash
	_trail.emitting = goblin.is_targetable()


func _get_clip() -> SpriteClipDef:
	var goblin := enemy as TreasureGoblinDungeonEnemy
	var look := _get_look()
	if goblin.phase == TreasureGoblinDungeonEnemy.Phase.TAUNT:
		return look.idle
	return look.walk


func _get_look() -> TreasureGoblinSpriteDef:
	return enemy.get_def().get_sprite() as TreasureGoblinSpriteDef
