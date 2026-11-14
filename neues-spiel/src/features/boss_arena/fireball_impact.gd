class_name FireballImpact
extends Node2D
## Der Einschlag eines Feuerballs (`spawnImpact` in wizardFireball.visuals.ts in TheIdle): ein
## `AnimatedSprite2D` mit dem Einschlag-Clip der `FireballSpriteConfig`, einmal abgespielt, am
## Treffer und am Bahnende. Er ist ein eigenes Objekt und gehört nicht zum Geschoss; er räumt sich
## selbst auf, wenn die Animation fertig ist. Kreisrund, deshalb nie gedreht. Mit
## `FireballSpriteConfig.use_effect_look` ist er ein Lichtblitz mit Funkenstoß (`CPUParticles2D`),
## additiv gezeichnet, und räumt sich nach `impact_lifetime_s` auf.

## Der Einschlag ist fertig und wird freigegeben.
signal finished(impact: FireballImpact)

var _sprite_frames: SpriteFrames = null
var _config: FireballSpriteConfig = null
var _effect_age_s: float = -1.0

@onready var _sprite: AnimatedSprite2D = %Sprite


## Gibt dem Einschlag, was er zum Zeigen braucht. Wird vor dem Einhängen aufgerufen; angewendet
## wird es in `_ready()`.
func setup(shared_frames: SpriteFrames, sprite_config: FireballSpriteConfig) -> void:
	_sprite_frames = shared_frames
	_config = sprite_config


func _ready() -> void:
	if _config.use_effect_look:
		_start_effect()
		return
	set_process(false)
	_sprite.sprite_frames = _sprite_frames
	_sprite.offset = -_config.pivot_px
	_sprite.scale = Vector2.ONE * _config.impact_scale
	_sprite.animation_finished.connect(_on_animation_finished)
	_sprite.play(FireballSpriteConfig.IMPACT_CLIP_NAME)


func _on_animation_finished() -> void:
	finished.emit(self)
	queue_free()


## Der Einschlag aus Effekten: Funken fliegen nach außen, ein Lichtblitz wächst und verblasst.
func _start_effect() -> void:
	var look := _config.effect_look
	_sprite.visible = false
	material = FireballEffectView.additive_material()
	_effect_age_s = 0.0
	var burst := CPUParticles2D.new()
	burst.amount = look.impact_particle_count
	burst.lifetime = look.impact_lifetime_s
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.spread = 180.0
	burst.gravity = Vector2.ZERO
	burst.initial_velocity_min = look.impact_speed * 0.5
	burst.initial_velocity_max = look.impact_speed
	burst.damping_min = look.impact_speed
	burst.damping_max = look.impact_speed * 2.0
	burst.scale_amount_min = look.trail_size_min
	burst.scale_amount_max = look.trail_size_max
	var faded := look.impact_color
	faded.a = 0.0
	burst.color_ramp = FireballEffectView.fade_ramp(look.impact_color, faded)
	burst.material = FireballEffectView.additive_material()
	add_child(burst)
	burst.emitting = true


func _process(delta: float) -> void:
	if _effect_age_s < 0.0:
		return
	_effect_age_s += delta
	queue_redraw()
	if _effect_age_s >= _config.effect_look.impact_lifetime_s:
		_effect_age_s = -1.0
		finished.emit(self)
		queue_free()


func _draw() -> void:
	if _effect_age_s < 0.0:
		return
	var look := _config.effect_look
	var progress := clampf(_effect_age_s / look.impact_lifetime_s, 0.0, 1.0)
	var flash := look.impact_color
	flash.a *= 1.0 - progress
	draw_circle(Vector2.ZERO, look.impact_flash_radius * (0.4 + 0.6 * progress), flash)
