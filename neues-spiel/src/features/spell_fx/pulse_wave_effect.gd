class_name PulseWaveEffect
extends Node2D
## Eine Welle des Pulsschlags (PRD Kettenblitz/Pulsschlag 7), vorgebaut im Pool (`PulseFx`) und
## immer wieder verwendet: Die Druckwelle läuft in `expand_ms` von der Mitte bis zum Radius (ein
## Viereck mit dem Shader `pulse_wave.gdshader`, das das Bild dahinter bricht; danach unsichtbar,
## damit es nichts kostet), Glut fliegt nach außen (`GPUParticles2D`), ein heller Kern leuchtet an
## der Mitte auf (`_draw`, additiv), am Boden bleibt eine Brandspur, die verblasst
## (`draw_ground`), ein kritischer Puls leuchtet kurz (`PointLight2D`). Die Stärke der Welle folgt
## dem Schaden (`PulseWave.get_damage_factor` an der Front). Mit der Rune Strudel wirbeln
## Glutstriche vom Rand zur Mitte (Etappe 10). Formen der Pulsschlag-Talente (PRD Talentbäume der
## Zauber 8): Mit einer Richtung (Feuerwalze) zeigen Welle, Brandspur und Glut nur den Halbkreis
## davor; nach innen (Implosion) läuft die Front vom Rand zur Mitte, ohne Glut nach außen, dafür
## mit den Glutstrichen des Sogs. Läuft über sein eigenes Alter.

## Ein additives Material für die Kerne aller Wellen.
static var _shared_material: CanvasItemMaterial = null
## Der Shader der Druckwelle (je Welle eigene Werte als `instance uniform`).
static var _wave_material: ShaderMaterial = null
## Ein weißes Bild für das Viereck der Welle (der Shader braucht UV von 0 bis 1).
static var _white_texture: ImageTexture = null

var _look: PulseLook = null
var _radius: float = 0.0
var _edge_damage_percent: float = 100.0
var _age_ms: float = -1.0
var _flash_factor: float = 1.0
var _wave_color: Color = Color.WHITE
var _core_color: Color = Color.WHITE
var _ember_color: Color = Color.WHITE
var _scorch_color: Color = Color.WHITE
var _has_light: bool = false
## Wie weit der Puls Gegner zur Mitte zieht (Rune Strudel); 0 = keine Striche.
var _pull_px: float = 0.0
## Die Richtung des Halbkreises (Feuerwalze); `Vector2.ZERO` = ein voller Ring.
var _facing: Vector2 = Vector2.ZERO
## Läuft die Front von außen nach innen (Implosion)?
var _inward: bool = false
var _quad: Node2D = null
var _particles: GPUParticles2D = null
## Die Striche des Strudels in einem eigenen Kind nach der Druckwelle: Ihr Shader bräche sie sonst
## mit dem Bild dahinter weg.
var _vortex: Node2D = null
var _light: PointLight2D = null


static func create(look: PulseLook) -> PulseWaveEffect:
	var wave := PulseWaveEffect.new()
	wave._look = look
	wave.visible = false
	if _shared_material == null:
		_shared_material = FireballEffectView.additive_material()
		_wave_material = ShaderMaterial.new()
		_wave_material.shader = load("res://src/features/spell_fx/pulse_wave.gdshader")
		var white := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		white.fill(Color.WHITE)
		_white_texture = ImageTexture.create_from_image(white)
	wave.material = _shared_material
	wave._quad = Node2D.new()
	wave._quad.material = _wave_material
	wave._quad.draw.connect(wave._draw_quad)
	wave.add_child(wave._quad)
	wave._vortex = Node2D.new()
	wave._vortex.use_parent_material = true
	wave._vortex.draw.connect(wave._draw_vortex)
	wave.add_child(wave._vortex)
	if look.ember_count > 0:
		wave._particles = wave._build_particles()
		wave.add_child(wave._particles)
	if look.crit_light_energy > 0.0:
		wave._light = StartSpellFx.build_light(1.0, look.core_color)
		wave.add_child(wave._light)
	return wave


## Spielt eine Welle um `center` mit diesem Radius. `edge_damage_percent` aus der `PulseConfig`
## (Stärke am Rand); `colors`: Welle, Kern, Glut, Brandspur; `flash_factor` dämpft Kern und Licht.
func play(
	center: Vector2,
	radius: float,
	edge_damage_percent: float,
	colors: Array[Color],
	flash_factor: float,
	with_particles: bool,
	with_light: bool,
	pull_px: float = 0.0,
	facing: Vector2 = Vector2.ZERO,
	inward: bool = false
) -> void:
	position = center
	_pull_px = pull_px
	_facing = facing.normalized()
	_inward = inward
	_radius = radius
	_edge_damage_percent = edge_damage_percent
	_wave_color = colors[0]
	_core_color = colors[1]
	_ember_color = colors[2]
	_scorch_color = colors[3]
	_flash_factor = flash_factor
	_age_ms = 0.0
	visible = true
	_quad.visible = true
	if _particles != null:
		_particles.emitting = false
		_tune_particles()
		if with_particles and not inward:
			_particles.restart()
	_has_light = with_light and _light != null
	if _light != null:
		_light.texture_scale = (
			radius * _look.light_radius_factor * 2.0 / StartSpellFx.GLOW_TEXTURE_SIZE_PX
		)
		_light.color = _core_color
	advance(0.0)


func is_active() -> bool:
	return _age_ms >= 0.0


func get_radius() -> float:
	return _radius


func get_center() -> Vector2:
	return position


## Die Richtung des Halbkreises; `Vector2.ZERO` bei einem vollen Ring.
func get_facing() -> Vector2:
	return _facing


## Läuft die Front von außen nach innen (Implosion)?
func runs_inward() -> bool:
	return _inward


func get_wave_color() -> Color:
	return _wave_color


func is_wave_visible() -> bool:
	return is_active() and _quad.visible


func has_light() -> bool:
	return is_active() and _has_light and _age_ms < _look.light_duration_ms


func has_particles() -> bool:
	return is_active() and _particles != null and _particles.emitting


## Der Radius der Front jetzt: läuft schnell an und wird langsamer (ease-out), am Ende der Radius.
## Nach innen: vom Radius aus, immer schneller zur Mitte (wie ein Sog).
func get_front_radius() -> float:
	var travel := clampf(_age_ms / _look.expand_ms, 0.0, 1.0)
	if _inward:
		return _radius * (1.0 - travel * travel)
	return _radius * (1.0 - pow(1.0 - travel, 3.0))


## Die Stärke der Welle an der Front (1 in der Mitte, am Rand `edge_damage_percent`), wie der
## Schaden eines Ziels dort.
func get_wave_strength() -> float:
	return PulseWave.get_damage_factor(get_front_radius(), _radius, _edge_damage_percent)


## Deckkraft des Kerns jetzt: voll am Anfang, nach `core_flash_ms` aus, gedämpft mit
## `flash_factor`.
func get_core_alpha() -> float:
	var share := clampf(_age_ms / _look.core_flash_ms, 0.0, 1.0)
	return (1.0 - share) * _flash_factor


## Die Stärke des Lichts jetzt (0 ohne Licht).
func get_light_energy() -> float:
	if not has_light():
		return 0.0
	var share := clampf(_age_ms / _look.light_duration_ms, 0.0, 1.0)
	return _look.crit_light_energy * _flash_factor * (1.0 - share)


## Wie lange die Welle samt Glut und Brandspur läuft, in Millisekunden.
func get_total_ms() -> float:
	var total := maxf(
		maxf(_look.expand_ms, _look.trail_duration_ms),
		maxf(_look.ember_lifetime_ms, _look.core_flash_ms)
	)
	return maxf(total, _look.vortex_duration_ms) if shows_vortex() else total


## Wirbeln Glutstriche nach innen (Rune Strudel)?
func shows_vortex() -> bool:
	return (_pull_px > 0.0 or _inward) and _look.vortex_streak_count > 0


## Wie weit die Striche des Strudels jetzt nach innen sind (0 am Rand, 1 am Ende ihres Wegs); -1,
## wenn keine zu sehen sind.
func get_vortex_progress() -> float:
	if not is_active() or not shows_vortex() or _age_ms >= _look.vortex_duration_ms:
		return -1.0
	return _age_ms / _look.vortex_duration_ms


func advance(delta_ms: float) -> void:
	if not is_active():
		return
	_age_ms += delta_ms
	if _age_ms >= get_total_ms():
		_finish()
		return
	_quad.visible = _age_ms < _look.expand_ms
	if _quad.visible:
		var travel := _age_ms / _look.expand_ms
		var fade := 1.0 - smoothstep(0.65, 1.0, travel)
		var half_size := _radius + _look.band_width_px
		_quad.set_instance_shader_parameter(&"half_size_px", half_size)
		_quad.set_instance_shader_parameter(&"front_px", get_front_radius())
		_quad.set_instance_shader_parameter(&"band_px", _look.band_width_px)
		_quad.set_instance_shader_parameter(
			&"strength", get_wave_strength() * _look.ring_alpha * fade
		)
		_quad.set_instance_shader_parameter(&"distortion_px", _look.distortion_px)
		_quad.set_instance_shader_parameter(&"wave_color", _wave_color)
		_quad.set_instance_shader_parameter(&"facing", _facing)
		_quad.queue_redraw()
	if _light != null:
		_light.enabled = has_light()
		_light.energy = get_light_energy()
	_vortex.queue_redraw()
	queue_redraw()


## Die Brandspur am Boden: ein glimmender Ring hinter der Front mit Glutpunkten, verblasst über
## `trail_duration_ms` (auf `canvas`, der Ebene des Bodens; Lage in dessen Koordinaten).
func draw_ground(canvas: CanvasItem) -> void:
	if not is_active() or _age_ms >= _look.trail_duration_ms:
		return
	var fade := 1.0 - _age_ms / _look.trail_duration_ms
	var front := get_front_radius()
	if front <= _look.trail_width_px:
		return
	var scorch := _scorch_color
	scorch.a *= fade * get_wave_strength()
	var arc_start := 0.0
	var arc_size := TAU
	if _facing != Vector2.ZERO:
		arc_start = _facing.angle() - PI / 2.0
		arc_size = PI
	canvas.draw_arc(
		position,
		front - _look.trail_width_px * 0.5,
		arc_start,
		arc_start + arc_size,
		64,
		scorch,
		_look.trail_width_px
	)
	var ember := _ember_color
	ember.a = fade * 0.8
	for index in _look.trail_ember_count:
		# Feste Lage je Punkt (keine Zufallszahl, damit die Spur nicht springt).
		var seed_value := fposmod(sin(index * 12.9898) * 43758.5453, 1.0)
		var angle := arc_start + arc_size * (index + seed_value * 0.6) / _look.trail_ember_count
		var depth := front - _look.trail_width_px * seed_value
		var flicker := 0.6 + 0.4 * sin(_age_ms * 0.02 + index)
		StartSpellFx.draw_glow(
			canvas,
			position + Vector2.from_angle(angle) * depth,
			_look.trail_width_px * (0.5 + seed_value) * flicker,
			ember
		)


func _draw() -> void:
	if not is_active():
		return
	var core_alpha := get_core_alpha()
	if core_alpha <= 0.0:
		return
	var share := clampf(_age_ms / _look.core_flash_ms, 0.0, 1.0)
	var core := _core_color
	core.a = core_alpha
	StartSpellFx.draw_glow(self, Vector2.ZERO, _look.core_radius_px * (0.7 + 0.6 * share), core)
	var hot := Color(1.0, 1.0, 1.0, core_alpha * 0.8)
	StartSpellFx.draw_glow(self, Vector2.ZERO, _look.core_radius_px * 0.35, hot)


## Die Striche des Strudels: vom Rand nach innen, dabei im Kreis gedreht (beschleunigt wie ein
## Sog), am Anfang und Ende blass.
func _draw_vortex() -> void:
	var progress := get_vortex_progress()
	if progress < 0.0:
		return
	var color := _ember_color.lerp(_core_color, _look.vortex_core_blend)
	color.a = _look.vortex_alpha * sin(progress * PI)
	var twist := deg_to_rad(_look.vortex_twist_deg)
	for index in _look.vortex_streak_count:
		# Feste Lage je Strich (keine Zufallszahl, damit die Striche nicht springen).
		var seed_value := fposmod(sin(index * 78.233) * 43758.5453, 1.0)
		var start_angle := TAU * (index + seed_value * 0.5) / _look.vortex_streak_count
		var head := _vortex_point(start_angle, progress, twist, seed_value)
		var tail_progress := maxf(0.0, progress - _look.vortex_streak_share)
		var tail := _vortex_point(start_angle, tail_progress, twist, seed_value)
		_vortex.draw_line(tail, head, color, _look.vortex_width_px, true)


func _vortex_point(start_angle: float, progress: float, twist: float, seed_value: float) -> Vector2:
	var pulled := progress * progress
	var distance := (
		_radius * (1.0 - _look.vortex_travel_share * pulled) * (0.85 + 0.15 * seed_value)
	)
	return Vector2.from_angle(start_angle + twist * pulled) * distance


func _draw_quad() -> void:
	var half_size := _radius + _look.band_width_px
	_quad.draw_texture_rect(
		_white_texture, Rect2(-half_size, -half_size, half_size * 2.0, half_size * 2.0), false
	)


func _finish() -> void:
	_age_ms = -1.0
	visible = false
	_quad.visible = false
	_has_light = false
	if _light != null:
		_light.enabled = false
	if _particles != null:
		_particles.emitting = false


## Glut fliegt in alle Richtungen nach außen und erreicht in ihrer Lebenszeit etwa den Rand.
func _build_particles() -> GPUParticles2D:
	var particles := GPUParticles2D.new()
	particles.amount = _look.ember_count
	particles.lifetime = _look.ember_lifetime_ms / 1000.0
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.emitting = false
	particles.texture = StartSpellFx.glow_texture()
	particles.material = FireballEffectView.additive_material()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 8.0
	process.direction = Vector3(1.0, 0.0, 0.0)
	process.spread = 180.0
	process.gravity = Vector3.ZERO
	var dot_scale := 7.0 / StartSpellFx.GLOW_TEXTURE_SIZE_PX
	process.scale_min = dot_scale * 0.5
	process.scale_max = dot_scale
	process.color_ramp = GradientTexture1D.new()
	particles.process_material = process
	return particles


## Tempo und Farbe der Glut für diesen Radius und diese Farben.
func _tune_particles() -> void:
	var process := _particles.process_material as ParticleProcessMaterial
	var is_half := _facing != Vector2.ZERO
	process.direction = Vector3(_facing.x, _facing.y, 0.0) if is_half else Vector3(1.0, 0.0, 0.0)
	process.spread = 90.0 if is_half else 180.0
	var speed := _radius / (_look.ember_lifetime_ms / 1000.0)
	process.initial_velocity_min = speed * 0.6
	process.initial_velocity_max = speed * 1.05
	var faded := _ember_color
	faded.a = 0.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	ramp.colors = PackedColorArray([_core_color, _ember_color, faded])
	(process.color_ramp as GradientTexture1D).gradient = ramp
