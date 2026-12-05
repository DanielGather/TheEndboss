class_name FireballImpact
extends Node2D
## Der Einschlag eines Feuerballs (`spawnImpact` in wizardFireball.visuals.ts in TheIdle): ein
## `AnimatedSprite2D` mit dem Einschlag-Clip der `FireballSpriteConfig`, einmal abgespielt, am
## Treffer und am Bahnende. Er ist ein eigenes Objekt und gehört nicht zum Geschoss; er räumt sich
## selbst auf, wenn die Animation fertig ist. Kreisrund, deshalb nie gedreht. Mit
## `FireballSpriteConfig.use_effect_look` ist er ein Lichtblitz mit Funkenstoß (`CPUParticles2D`),
## additiv gezeichnet, und räumt sich nach `impact_lifetime_s` auf. In Frost oder Blitz (PRD
## Elemente und Zustände 6.5) kommt das Element dazu (`ElementLook`, Gruppe „Einschlag“): Frost ein
## Reifring am Boden, Blitz eine Verästelung und ein hellerer Lichtblitz. „Blitzen verringern“
## dämpft jeden Lichtblitz (`flash_factor`).

## Der Einschlag ist fertig und wird freigegeben.
signal finished(impact: FireballImpact)

## So viele Knicke hat ein Ast der Verästelung (reine Zeichen-Auflösung).
const FORK_SEGMENTS: int = 4

var _sprite_frames: SpriteFrames = null
var _config: FireballSpriteConfig = null
var _effect_age_s: float = -1.0
var _element_look: ElementLook = null
var _flash_factor: float = 1.0
var _forks: Array[PackedVector2Array] = []

@onready var _sprite: AnimatedSprite2D = %Sprite


## Gibt dem Einschlag, was er zum Zeigen braucht. Wird vor dem Einhängen aufgerufen; angewendet
## wird es in `_ready()`.
## `element_look`: Ring und Verästelung des Elements (`null` = Feuer), `flash_factor`: Helligkeit
## des Lichtblitzes (1 = voll).
func setup(
	shared_frames: SpriteFrames,
	sprite_config: FireballSpriteConfig,
	element_look: ElementLook = null,
	flash_factor: float = 1.0
) -> void:
	_sprite_frames = shared_frames
	_config = sprite_config
	_element_look = element_look
	_flash_factor = flash_factor


func get_element_look() -> ElementLook:
	return _element_look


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
	_build_forks()


## Die Äste der Verästelung (Blitz): gezackt vom Einschlag nach außen.
func _build_forks() -> void:
	if _element_look == null or _element_look.impact_fork_count <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var length := _element_look.impact_fork_length
	for fork_index in _element_look.impact_fork_count:
		var direction := Vector2.from_angle(
			TAU * fork_index / _element_look.impact_fork_count + rng.randf_range(-0.4, 0.4)
		)
		var fork := PackedVector2Array([Vector2.ZERO])
		for segment in FORK_SEGMENTS:
			var along := direction * length * float(segment + 1) / FORK_SEGMENTS
			fork.append(along + direction.orthogonal() * rng.randf_range(-0.25, 0.25) * length)
		_forks.append(fork)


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
	var flash_strength := _element_look.impact_flash_factor if _element_look != null else 1.0
	flash.a = clampf(flash.a * flash_strength * _flash_factor, 0.0, 1.0) * (1.0 - progress)
	draw_circle(Vector2.ZERO, look.impact_flash_radius * (0.4 + 0.6 * progress), flash)
	if _element_look == null:
		return
	var detail := _element_look.condition_highlight_color
	detail.a *= 1.0 - progress
	if _element_look.impact_ring_radius > 0.0:
		var ring_radius := _element_look.impact_ring_radius * (0.3 + 0.7 * ease(progress, 0.4))
		draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 32, detail, _element_look.impact_ring_width)
	for fork in _forks:
		draw_polyline(fork, detail, 2.0)
