class_name RotatingBeamsView
extends Node2D
## Das Strahlenkreuz in der Szene (PRD Warlock-Mechaniken, Abschnitt 4): Partikelstoß beim
## Ausblenden und Erscheinen, der glühende Bodenkreis in der Mitte, dünne blinkende Linien mit
## Pfeil-Bögen in Drehrichtung in der Vorwarnung, dann die Strahlen (ein breiteres, dunkles Glühen
## unter einem helleren Kern, additiv, dazu Funken entlang jedes Strahls), ein pulsierender
## Lichtkreis am Warlock und das Verblassen. Die Ansicht führt nur aus: Zustand, Winkel und Treffer
## entscheidet die Domain (`RotatingBeamsAbility`); die Ansicht folgt ihr (`show_beams`). Alle
## Farben, Breiten und Zahlen kommen aus der `WarlockRotatingBeamsConfig` (Regel 8). Die Wurzel
## sitzt im Ursprung der Arena.

## Kantenlänge der Verlaufs-Textur in Pixeln (reine Zeichen-Auflösung).
const GRADIENT_TEXTURE_SIZE_PX: int = 64
## Wie fein ein Kreis oder Bogen gezeichnet wird (Zahl der Ecken; reine Zeichen-Auflösung).
const ARC_POINTS: int = 24
## Wie weit ein Pfeil-Bogen der Vorwarnung reicht (Bogenmaß) und wie groß seine Spitze ist.
const ARROW_ARC_RAD: float = 0.7
## Wie weit der Bogen von der Linie entfernt beginnt (Bogenmaß).
const ARROW_ARC_START_RAD: float = 0.2
const ARROW_HEAD_PX: float = 14.0
## Wie weit die Pfeil-Bögen vom Warlock entfernt liegen, im Verhältnis zum inneren Schutzradius.
const ARROW_RADIUS_FACTOR: float = 2.0
## Wie lange ein Funke der Strahlen lebt, in Sekunden, und wie schnell er seitlich wegfliegt.
const SPARK_LIFETIME_S: float = 0.5
const SPARK_SPEED_PX: float = 120.0
## Wie lange der Partikelstoß beim Teleport lebt, in Sekunden, und wie schnell die Funken sind.
const BURST_LIFETIME_S: float = 0.5
const BURST_SPEED_PX: float = 260.0
## Wie stark der Lichtkreis am Warlock pulsiert (0 = gar nicht).
const MUZZLE_PULSE_DEPTH: float = 0.25

var _config: WarlockRotatingBeamsConfig = null
var _arena_size: Vector2 = Vector2.ZERO
var _additive_material: CanvasItemMaterial = null
var _glow_texture: GradientTexture2D = null
var _time_s: float = 0.0
var _previous_state: RotatingBeamsAbility.State = RotatingBeamsAbility.State.IDLE
var _state: RotatingBeamsAbility.State = RotatingBeamsAbility.State.IDLE
var _progress: float = 0.0
var _boss_position: Vector2 = Vector2.ZERO
var _rotation_direction: float = 1.0
var _beam_angles: Array[float] = []
var _glow_lines: Array[Line2D] = []
var _core_lines: Array[Line2D] = []
var _telegraph_lines: Array[Line2D] = []
var _sparks: Array[GPUParticles2D] = []

@onready var _beams: Node2D = %Beams
@onready var _burst: GPUParticles2D = %Burst
@onready var _muzzle: Sprite2D = %Muzzle


## Gibt der Ansicht die Config und die Größe der Arena. Wird nach dem Einhängen aufgerufen (die
## Knoten sind dann bereit).
func setup(config: WarlockRotatingBeamsConfig, arena_size: Vector2) -> void:
	_config = config
	_arena_size = arena_size
	_additive_material = CanvasItemMaterial.new()
	_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_texture = _build_glow_texture()
	_setup_beam_nodes()
	_setup_burst()
	_setup_muzzle()
	_hide_everything()


func _process(delta: float) -> void:
	_time_s += delta
	if _config == null or _state == RotatingBeamsAbility.State.IDLE:
		return
	_update_pulse()
	queue_redraw()


func _draw() -> void:
	if _config == null:
		return
	match _state:
		RotatingBeamsAbility.State.MARKER, RotatingBeamsAbility.State.TELEPORT_IN:
			_draw_marker()
		RotatingBeamsAbility.State.TELEGRAPH:
			_draw_direction_arrows()


## Zeigt den Zustand der Fähigkeit mit den Strahlen auf der Mitte des Warlock.
func show_beams(beams: RotatingBeamsAbility, boss_position: Vector2, arena_size: Vector2) -> void:
	_previous_state = _state
	_state = beams.get_state()
	_progress = beams.get_state_progress()
	_boss_position = boss_position
	_rotation_direction = beams.get_rotation_direction()
	_beam_angles = beams.get_beam_angles()
	if _state == RotatingBeamsAbility.State.IDLE:
		_hide_everything()
		return
	_play_teleport_burst_if_entered()
	_update_beam_nodes(beams, arena_size)
	_update_pulse()
	queue_redraw()


## Versteckt alles (nichts läuft oder der Boss ist besiegt).
func hide_beams() -> void:
	_state = RotatingBeamsAbility.State.IDLE
	_previous_state = RotatingBeamsAbility.State.IDLE
	_hide_everything()


## Für welche Arena die Ansicht eingerichtet ist (Nullvektor, solange `setup` fehlt).
func get_arena_size() -> Vector2:
	return _arena_size


## Die Linie des Strahls mit dieser Nummer vom Warlock aus (die Spitze liegt am Ende der Linie).
func get_beam_points(beam_index: int) -> PackedVector2Array:
	return _core_lines[beam_index].points


## Sind die Strahlen (Kern und Glühen) gerade zu sehen?
func are_beams_visible() -> bool:
	return _beams.visible and not _core_lines.is_empty() and _core_lines[0].visible


## Sind die dünnen Linien der Vorwarnung gerade zu sehen?
func are_telegraph_lines_visible() -> bool:
	return not _telegraph_lines.is_empty() and _telegraph_lines[0].visible


## Ist der Bodenkreis in der Mitte gerade zu sehen?
func is_marker_visible() -> bool:
	return (
		_state == RotatingBeamsAbility.State.MARKER
		or _state == RotatingBeamsAbility.State.TELEPORT_IN
	)


func _hide_everything() -> void:
	_beams.visible = false
	_muzzle.visible = false
	_burst.emitting = false
	for line in _glow_lines + _core_lines + _telegraph_lines:
		line.visible = false
	for sparks in _sparks:
		sparks.emitting = false
	queue_redraw()


## Der Partikelstoß: dunkelrot am alten Ort beim Ausblenden, in der Mitte beim Erscheinen.
func _play_teleport_burst_if_entered() -> void:
	if _state == _previous_state:
		return
	if _state == RotatingBeamsAbility.State.TELEPORT_OUT:
		_burst.position = _boss_position
	elif _state == RotatingBeamsAbility.State.TELEPORT_IN:
		_burst.position = _arena_size / 2.0
	else:
		return
	_burst.restart()
	_burst.emitting = _config.teleport_particle_amount > 0


## Linien, Glühen und Funken folgen den Winkeln der Domain; welche Schicht zu sehen ist, hängt vom
## Zustand ab.
func _update_beam_nodes(beams: RotatingBeamsAbility, arena_size: Vector2) -> void:
	var is_warning := _state == RotatingBeamsAbility.State.TELEGRAPH
	var is_firing := (
		_state == RotatingBeamsAbility.State.ACTIVE or _state == RotatingBeamsAbility.State.FADE_OUT
	)
	var fade := 1.0
	if _state == RotatingBeamsAbility.State.FADE_OUT:
		fade = 1.0 - _progress
	var length := beams.get_beam_length(arena_size)
	_beams.visible = is_warning or is_firing
	for beam_index in _core_lines.size():
		var tip := Vector2.from_angle(_beam_angles[beam_index]) * length
		_telegraph_lines[beam_index].visible = is_warning
		_telegraph_lines[beam_index].points = PackedVector2Array([Vector2.ZERO, tip])
		_glow_lines[beam_index].visible = is_firing
		_glow_lines[beam_index].points = PackedVector2Array([Vector2.ZERO, tip])
		_glow_lines[beam_index].modulate.a = _config.glow_alpha * fade
		_core_lines[beam_index].visible = is_firing
		_core_lines[beam_index].points = PackedVector2Array([Vector2.ZERO, tip])
		_core_lines[beam_index].modulate.a = fade
		_update_sparks(beam_index, length, is_firing)
	_beams.position = _boss_position
	_muzzle.visible = _state >= RotatingBeamsAbility.State.TELEPORT_IN
	_muzzle.position = _boss_position


func _update_sparks(beam_index: int, length: float, is_firing: bool) -> void:
	var sparks := _sparks[beam_index]
	sparks.emitting = is_firing and _config.particles_per_beam > 0 and _progress < 1.0
	var direction := Vector2.from_angle(_beam_angles[beam_index])
	var inner := _config.inner_safe_radius_px
	sparks.position = direction * (inner + (length - inner) / 2.0)
	sparks.rotation = _beam_angles[beam_index]
	(sparks.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(
		(length - inner) / 2.0, 1.0, 1.0
	)


## Der Lichtkreis am Warlock pulsiert.
func _update_pulse() -> void:
	var pulse := 1.0 + MUZZLE_PULSE_DEPTH * sin(TAU * _config.pulse_hz * _time_s)
	var full_scale := _config.muzzle_radius_px * 2.0 / GRADIENT_TEXTURE_SIZE_PX
	_muzzle.scale = Vector2.ONE * full_scale * pulse


## Der Bodenkreis: ein pulsierender, glühender Kreis in der Mitte der Arena; beim Erscheinen des
## Warlock blendet er mit aus.
func _draw_marker() -> void:
	var opacity := 1.0
	if _state == RotatingBeamsAbility.State.TELEPORT_IN:
		opacity = 1.0 - _progress
	var pulse := 0.7 + 0.3 * sin(TAU * _config.pulse_hz * _time_s)
	var marker_color := Color(_config.color_marker, _config.color_marker.a * pulse * opacity)
	var center := _arena_size / 2.0
	draw_circle(center, _config.marker_radius_px, Color(marker_color, marker_color.a * 0.35))
	draw_arc(
		center,
		_config.marker_radius_px,
		0.0,
		TAU,
		ARC_POINTS,
		marker_color,
		_config.telegraph_width_px
	)


## Pfeil-Bögen zwischen den Linien, in Drehrichtung: Sie zeigen vorab, wohin sich die Strahlen
## drehen.
func _draw_direction_arrows() -> void:
	var radius := _config.inner_safe_radius_px * ARROW_RADIUS_FACTOR
	var blink := 0.6 + 0.4 * sin(TAU * _config.pulse_hz * _time_s)
	var color := Color(_config.color_outer, clampf(_config.telegraph_alpha * 2.5 * blink, 0.0, 1.0))
	for angle in _beam_angles:
		var from_angle := angle + _rotation_direction * ARROW_ARC_START_RAD
		var to_angle := from_angle + _rotation_direction * ARROW_ARC_RAD
		draw_arc(
			_boss_position,
			radius,
			minf(from_angle, to_angle),
			maxf(from_angle, to_angle),
			ARC_POINTS,
			color,
			_config.telegraph_width_px
		)
		_draw_arrow_head(radius, to_angle, color)


## Die Spitze eines Pfeil-Bogens am Ende des Bogens, in Drehrichtung.
func _draw_arrow_head(radius: float, end_angle: float, color: Color) -> void:
	var tip := _boss_position + Vector2.from_angle(end_angle) * radius
	var tangent := Vector2.from_angle(end_angle + _rotation_direction * PI / 2.0)
	var outward := Vector2.from_angle(end_angle)
	var points := PackedVector2Array(
		[
			tip - tangent * ARROW_HEAD_PX + outward * ARROW_HEAD_PX / 2.0,
			tip,
			tip - tangent * ARROW_HEAD_PX - outward * ARROW_HEAD_PX / 2.0,
		]
	)
	draw_polyline(points, color, _config.telegraph_width_px)


## Für jeden Strahl: dünne Linie der Vorwarnung, Glühen, Kern und Funken. Die Anzahl kommt aus der
## Config.
func _setup_beam_nodes() -> void:
	for beam_index in _config.beam_count:
		_telegraph_lines.append(_add_line(_config.telegraph_width_px, _config.color_outer))
		_telegraph_lines[beam_index].modulate.a = _config.telegraph_alpha
		_glow_lines.append(
			_add_line(_config.beam_width_px * _config.glow_width_factor, _config.color_outer)
		)
		_core_lines.append(_add_line(_config.beam_width_px, _config.color_core))
		_sparks.append(_add_sparks())


func _add_line(width: float, color: Color) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.default_color = color
	line.material = _additive_material
	line.begin_cap_mode = Line2D.LINE_CAP_NONE
	line.end_cap_mode = Line2D.LINE_CAP_NONE
	_beams.add_child(line)
	return line


## Funken entlang eines Strahls, die seitlich wegfliegen. Ort und Länge setzt `_update_sparks`.
func _add_sparks() -> GPUParticles2D:
	var sparks := GPUParticles2D.new()
	sparks.amount = maxi(_config.particles_per_beam, 1)
	sparks.lifetime = SPARK_LIFETIME_S
	sparks.local_coords = false
	sparks.emitting = false
	sparks.texture = _glow_texture
	sparks.material = _additive_material
	var spark_material := ParticleProcessMaterial.new()
	spark_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spark_material.emission_box_extents = Vector3.ONE
	spark_material.direction = Vector3(0.0, 1.0, 0.0)
	spark_material.spread = 90.0
	spark_material.gravity = Vector3.ZERO
	spark_material.initial_velocity_min = SPARK_SPEED_PX / 2.0
	spark_material.initial_velocity_max = SPARK_SPEED_PX
	var spark_scale := _config.beam_width_px / 2.0 / GRADIENT_TEXTURE_SIZE_PX
	spark_material.scale_min = spark_scale
	spark_material.scale_max = spark_scale * 2.0
	spark_material.color_ramp = _build_fade_ramp()
	sparks.process_material = spark_material
	_beams.add_child(sparks)
	return sparks


func _setup_burst() -> void:
	_burst.amount = maxi(_config.teleport_particle_amount, 1)
	_burst.lifetime = BURST_LIFETIME_S
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.local_coords = false
	_burst.emitting = false
	_burst.texture = _glow_texture
	_burst.material = _additive_material
	var burst_material := ParticleProcessMaterial.new()
	burst_material.gravity = Vector3.ZERO
	burst_material.direction = Vector3(1.0, 0.0, 0.0)
	burst_material.spread = 180.0
	burst_material.initial_velocity_min = BURST_SPEED_PX / 2.0
	burst_material.initial_velocity_max = BURST_SPEED_PX
	var burst_scale := _config.beam_width_px / GRADIENT_TEXTURE_SIZE_PX
	burst_material.scale_min = burst_scale
	burst_material.scale_max = burst_scale * 2.0
	burst_material.color_ramp = _build_fade_ramp()
	_burst.process_material = burst_material


func _setup_muzzle() -> void:
	_muzzle.texture = _glow_texture
	_muzzle.material = _additive_material
	_muzzle.modulate = Color(_config.color_core, 0.8)


## Ein Farbverlauf für Partikel: hell am Anfang, dunkelrot, am Ende durchsichtig.
func _build_fade_ramp() -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray(
		[_config.color_core, _config.color_outer, Color(_config.color_outer, 0.0)]
	)
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	return ramp


## Ein runder Verlauf: hell in der Mitte, nach außen durchsichtig.
func _build_glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray(
		[_config.color_core, Color(_config.color_outer, 0.6), Color(_config.color_outer, 0.0)]
	)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = GRADIENT_TEXTURE_SIZE_PX
	texture.height = GRADIENT_TEXTURE_SIZE_PX
	return texture
