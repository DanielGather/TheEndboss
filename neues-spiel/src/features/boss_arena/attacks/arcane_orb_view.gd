class_name ArcaneOrbView
extends Node2D
## Eine Arkankugel in der Szene (PRD Warlock-Mechaniken, Abschnitt 2): das umgefärbte Feuerball-Bild
## (oder ein leuchtender Kreis), dahinter ein pulsierendes, additives Glühen, dazu ein Schweif aus
## Partikeln. Das Bild dreht sich in Flugrichtung. Die Ansicht führt nur aus: Wo die Kugel ist,
## entscheidet die Domain (`ArcaneOrbAbility`); die Ansicht folgt ihr (`show_orb`). Die Ansichten
## kommen aus einem Pool des Boss (`release`/`show_orb`), denn mehrere Kugeln fliegen gleichzeitig.
## Farben, Größen und Zahlen kommen aus der `WarlockArcaneOrbConfig` (Regel 8), die Bausteine teilen
## sich alle Kugeln (`ArcaneOrbArt`).

var _config: WarlockArcaneOrbConfig = null
var _art: ArcaneOrbArt = null
var _orb_id: int = 0
var _pulse_time_s: float = 0.0

@onready var _glow: Sprite2D = %Glow
@onready var _sprite: AnimatedSprite2D = %Sprite
@onready var _disc: Sprite2D = %Disc
@onready var _trail: GPUParticles2D = %Trail


## Gibt der Ansicht, was sie zum Zeigen braucht. Wird vor dem Einhängen aufgerufen; angewendet wird
## es in `_ready()`.
func setup(config: WarlockArcaneOrbConfig, art: ArcaneOrbArt) -> void:
	_config = config
	_art = art


func _ready() -> void:
	_setup_glow()
	_setup_body()
	_setup_trail()
	release()


func _process(delta: float) -> void:
	_pulse_time_s += delta
	var pulse := 1.0 + _config.glow_pulse_amount * sin(TAU * _config.glow_pulse_hz * _pulse_time_s)
	_glow.scale = Vector2.ONE * _get_glow_scale() * pulse


## Zeigt die Kugel der Domain: auf ihrem Ort, in ihrer Flugrichtung.
func show_orb(orb: ArcaneOrb) -> void:
	_orb_id = orb.id
	position = orb.position
	rotation = orb.get_rotation_rad()
	if not visible:
		visible = true
		_trail.restart()
		set_process(true)


## Die Kugel ist weg: Die Ansicht versteckt sich und geht zurück in den Pool.
func release() -> void:
	_orb_id = 0
	visible = false
	set_process(false)


## Die Nummer der Kugel der Domain, 0 im Pool: Der Boss ordnet damit Ansicht und Kugel zu.
func get_orb_id() -> int:
	return _orb_id


func _setup_glow() -> void:
	_glow.texture = _art.glow_texture
	_glow.material = _art.additive_material
	_glow.modulate = Color(_config.glow_tint, _config.glow_alpha)
	_glow.scale = Vector2.ONE * _get_glow_scale()


## Die Größe des Glühens: ein Vielfaches des Trefferkreises (die Textur ist ein runder Verlauf).
func _get_glow_scale() -> float:
	return (
		_config.hitbox_radius_px
		* _config.glow_radius_factor
		* 2.0
		/ ArcaneOrbArt.GLOW_TEXTURE_SIZE_PX
	)


func _setup_body() -> void:
	_sprite.visible = _config.use_fireball_sprite
	_disc.visible = not _config.use_fireball_sprite
	_disc.texture = _art.glow_texture
	_disc.scale = (
		_config.body_stretch
		* _config.scale
		* _config.hitbox_radius_px
		* 2.0
		/ ArcaneOrbArt.GLOW_TEXTURE_SIZE_PX
	)
	if not _config.use_fireball_sprite:
		return
	_sprite.sprite_frames = _art.frames
	_sprite.material = _art.recolor_material
	# Das Bild hängt mit dem Flugkopf an der Position, die Skalierung wirkt um ihn.
	_sprite.offset = -_config.sprite.pivot_px
	_sprite.rotation_degrees = _config.sprite.flight_rotation_offset_deg
	_sprite.scale = Vector2.ONE * _config.scale
	_sprite.play(FireballSpriteConfig.FLIGHT_CLIP_NAME)


## Der Schweif bleibt in der Welt liegen (nicht lokal), während die Kugel weiterfliegt.
func _setup_trail() -> void:
	_trail.amount = maxi(_config.trail_amount, 1)
	_trail.emitting = _config.trail_amount > 0
	_trail.lifetime = _config.trail_lifetime_s
	_trail.local_coords = false
	_trail.texture = _art.glow_texture
	_trail.material = _art.additive_material
	var particle_material := ParticleProcessMaterial.new()
	particle_material.gravity = Vector3.ZERO
	particle_material.direction = Vector3.ZERO
	particle_material.initial_velocity_min = 0.0
	particle_material.initial_velocity_max = 0.0
	var particle_scale := (
		_config.hitbox_radius_px
		* _config.trail_size_factor
		* 2.0
		/ ArcaneOrbArt.GLOW_TEXTURE_SIZE_PX
	)
	particle_material.scale_min = particle_scale
	particle_material.scale_max = particle_scale
	var color_ramp := GradientTexture1D.new()
	color_ramp.gradient = _art.trail_gradient
	particle_material.color_ramp = color_ramp
	_trail.process_material = particle_material
