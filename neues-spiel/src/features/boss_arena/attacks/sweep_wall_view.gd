class_name SweepWallView
extends Node2D
## Die Feuerwand in der Szene (PRD Warlock-Mechaniken, Abschnitt 3): In der Vorwarnung glüht der
## Rand der Startseite (ein pulsierender Streifen mit Pfeilen in Laufrichtung), danach fährt der
## Körper der Wand (Shader oder Farbverlauf, additiv) mit heller, flackernder Vorderkante, Funken
## nach hinten und einem verblassenden Nachglühen. Die Ansicht führt nur aus: Zustand, Seite und Ort
## entscheidet die Domain (`SweepWallAbility`); die Ansicht folgt ihr (`show_wall`). Alle Farben,
## Größen und Zahlen kommen aus der `WarlockSweepWallConfig` (Regel 8). Die Wurzel sitzt im Ursprung
## der Arena.

const BODY_SHADER: Shader = preload("res://src/features/boss_arena/attacks/sweep_wall.gdshader")
## Kantenlänge der Verlaufs-Texturen in Pixeln (reine Zeichen-Auflösung).
const GRADIENT_TEXTURE_SIZE_PX: int = 64
## Kantenlänge der Textur eines Funkens in Pixeln.
const DOT_TEXTURE_SIZE_PX: int = 16
## Wie lange ein Funke lebt, in Sekunden.
const SPARK_LIFETIME_S: float = 0.5
## Geschwindigkeit der Funken nach hinten (kleinste und größte), in Einheiten pro Sekunde.
const SPARK_SPEED_MIN_PX: float = 150.0
const SPARK_SPEED_MAX_PX: float = 350.0
## Wie weit die Funken streuen, in Grad.
const SPARK_SPREAD_DEG: float = 25.0
## Wie sehr die Vorderkante flackert (0 = gar nicht, 1 = bis ganz dunkel).
const EDGE_FLICKER_DEPTH: float = 0.4

var _config: WarlockSweepWallConfig = null
var _time_s: float = 0.0
var _telegraph_origin: SweepWallAbility.Origin = SweepWallAbility.Origin.LEFT
var _is_telegraphing: bool = false
var _arena_size: Vector2 = Vector2.ZERO

@onready var _body: TextureRect = %Body
@onready var _trail: TextureRect = %Trail
@onready var _edge: Line2D = %Edge
@onready var _sparks: GPUParticles2D = %Sparks


## Gibt der Ansicht die Config und die Größe der Arena. Wird nach dem Einhängen aufgerufen (die
## Knoten sind dann bereit).
func setup(config: WarlockSweepWallConfig, arena_size: Vector2) -> void:
	_config = config
	_arena_size = arena_size
	_setup_body()
	_setup_trail()
	_setup_edge()
	_setup_sparks()
	hide_wall()


func _process(delta: float) -> void:
	_time_s += delta
	if _config == null:
		return
	_edge.modulate.a = (
		1.0 - EDGE_FLICKER_DEPTH * 0.5 * (1.0 + sin(TAU * _config.edge_flicker_hz * _time_s))
	)
	if _is_telegraphing:
		queue_redraw()


func _draw() -> void:
	if not _is_telegraphing or _config == null:
		return
	var pulse := 0.6 + 0.4 * sin(TAU * _config.telegraph_pulse_hz * _time_s)
	var strip_color := Color(_config.color_telegraph, _config.color_telegraph.a * pulse)
	var strip_x := 0.0
	var direction := 1.0
	if _telegraph_origin == SweepWallAbility.Origin.RIGHT:
		strip_x = _arena_size.x - _config.telegraph_strip_width_px
		direction = -1.0
	draw_rect(Rect2(strip_x, 0.0, _config.telegraph_strip_width_px, _arena_size.y), strip_color)
	_draw_chevrons(strip_x + _config.telegraph_strip_width_px / 2.0, direction, strip_color)


## Zeigt den Zustand der Fähigkeit: Vorwarnung am Rand, fahrende Wand oder nichts.
func show_wall(wall: SweepWallAbility) -> void:
	match wall.get_state():
		SweepWallAbility.State.IDLE:
			hide_wall()
		SweepWallAbility.State.TELEGRAPH:
			_show_telegraph(wall)
		SweepWallAbility.State.SWEEPING:
			_show_sweep(wall)


## Für welche Arena die Ansicht eingerichtet ist (Nullvektor, solange `setup` fehlt).
func get_arena_size() -> Vector2:
	return _arena_size


## Ist die Vorwarnung gerade zu sehen?
func is_telegraph_visible() -> bool:
	return _is_telegraphing


## Ist die fahrende Wand gerade zu sehen?
func is_wall_visible() -> bool:
	return _body.visible


func _show_telegraph(wall: SweepWallAbility) -> void:
	_body.visible = false
	_trail.visible = false
	_edge.visible = false
	_sparks.emitting = false
	_is_telegraphing = true
	_telegraph_origin = wall.get_origin()
	queue_redraw()


func _show_sweep(wall: SweepWallAbility) -> void:
	_is_telegraphing = false
	queue_redraw()
	var half_width := _config.width_px / 2.0
	var direction := 1.0 if wall.get_origin() == SweepWallAbility.Origin.LEFT else -1.0
	var center_x := wall.get_center_x()
	var lead_x := center_x + direction * half_width

	_body.visible = true
	_body.position = Vector2(center_x - half_width, 0.0)
	_body.flip_h = direction < 0.0
	if _config.use_shader:
		(_body.material as ShaderMaterial).set_shader_parameter(&"direction", direction)

	_trail.visible = _config.trail_enabled
	_trail.flip_h = direction < 0.0
	var trail_left := center_x - half_width - _config.trail_length_px
	if direction < 0.0:
		trail_left = center_x + half_width
	_trail.position = Vector2(trail_left, 0.0)

	_edge.visible = true
	_edge.position = Vector2(lead_x, 0.0)

	_sparks.position = Vector2(lead_x, _arena_size.y / 2.0)
	_sparks.emitting = _config.particle_amount > 0
	(_sparks.process_material as ParticleProcessMaterial).direction = Vector3(-direction, 0.0, 0.0)


## Versteckt Vorwarnung und Wand (der Boss ist besiegt oder nichts läuft).
func hide_wall() -> void:
	_is_telegraphing = false
	_body.visible = false
	_trail.visible = false
	_edge.visible = false
	_sparks.emitting = false
	queue_redraw()


## Pfeile in Laufrichtung, gleichmäßig über die Höhe des Streifens verteilt.
func _draw_chevrons(center_x: float, direction: float, color: Color) -> void:
	var size := _config.telegraph_chevron_size_px
	var count := _config.telegraph_chevron_count
	for chevron_index in count:
		var center_y := _arena_size.y * (chevron_index + 0.5) / count
		var points := PackedVector2Array(
			[
				Vector2(center_x - direction * size / 2.0, center_y - size / 2.0),
				Vector2(center_x + direction * size / 2.0, center_y),
				Vector2(center_x - direction * size / 2.0, center_y + size / 2.0),
			]
		)
		draw_polyline(points, Color(color, 1.0), _config.edge_width_px)


func _setup_body() -> void:
	_body.size = Vector2(_config.width_px, _arena_size.y)
	_body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_body.stretch_mode = TextureRect.STRETCH_SCALE
	_body.texture = _build_horizontal_gradient(
		[_config.color_back, _config.color_core, _config.color_edge], [0.0, 0.8, 1.0]
	)
	_body.material = _build_body_material()


## Mit Shader färbt er die Wand; ohne bleibt der einfache Verlauf, additiv.
func _build_body_material() -> Material:
	if _config.use_shader:
		var shader_material := ShaderMaterial.new()
		shader_material.shader = BODY_SHADER
		shader_material.set_shader_parameter(&"color_core", _config.color_core)
		shader_material.set_shader_parameter(&"color_edge", _config.color_edge)
		shader_material.set_shader_parameter(&"color_back", _config.color_back)
		shader_material.set_shader_parameter(&"scroll_speed", _config.noise_scroll_speed)
		return shader_material
	return _build_additive_material()


func _setup_trail() -> void:
	_trail.size = Vector2(_config.trail_length_px, _arena_size.y)
	_trail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_trail.stretch_mode = TextureRect.STRETCH_SCALE
	_trail.texture = _build_horizontal_gradient(
		[Color(_config.color_core, 0.0), Color(_config.color_core, 0.5)], [0.0, 1.0]
	)
	_trail.material = _build_additive_material()


func _setup_edge() -> void:
	_edge.width = _config.edge_width_px
	_edge.default_color = _config.color_edge
	_edge.points = PackedVector2Array([Vector2.ZERO, Vector2(0.0, _arena_size.y)])
	_edge.material = _build_additive_material()


## Funken aus einer Linie über die ganze Höhe, die nach hinten wegfliegen.
func _setup_sparks() -> void:
	_sparks.amount = maxi(_config.particle_amount, 1)
	_sparks.lifetime = SPARK_LIFETIME_S
	_sparks.local_coords = false
	_sparks.texture = _build_dot_texture()
	_sparks.material = _build_additive_material()
	var spark_material := ParticleProcessMaterial.new()
	spark_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spark_material.emission_box_extents = Vector3(1.0, _arena_size.y / 2.0, 1.0)
	spark_material.gravity = Vector3.ZERO
	spark_material.spread = SPARK_SPREAD_DEG
	spark_material.initial_velocity_min = SPARK_SPEED_MIN_PX
	spark_material.initial_velocity_max = SPARK_SPEED_MAX_PX
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 1.0])
	fade.colors = PackedColorArray([_config.color_edge, Color(_config.color_core, 0.0)])
	var color_ramp := GradientTexture1D.new()
	color_ramp.gradient = fade
	spark_material.color_ramp = color_ramp
	_sparks.process_material = spark_material


func _build_additive_material() -> CanvasItemMaterial:
	var additive_material := CanvasItemMaterial.new()
	additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return additive_material


func _build_horizontal_gradient(
	gradient_colors: Array[Color], gradient_offsets: Array[float]
) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(gradient_offsets)
	gradient.colors = PackedColorArray(gradient_colors)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.0, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = GRADIENT_TEXTURE_SIZE_PX
	texture.height = 1
	return texture


func _build_dot_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(Color.WHITE, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = DOT_TEXTURE_SIZE_PX
	texture.height = DOT_TEXTURE_SIZE_PX
	return texture
