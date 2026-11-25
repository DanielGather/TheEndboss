class_name DarknessView
extends Node2D
## Zeigt Dunkelheit und Laternen (PRD Boss4_Archivar, Abschnitt 5.6). Was brennt, entscheiden die
## `DarknessLights`. Die Dunkelheit liegt über der Welt, das HUD in seinem eigenen `CanvasLayer`.

## So viele Lichter kennt der Shader (`MAX_LIGHTS`).
const SHADER_LIGHTS: int = 16

## Der Shader der Dunkelheit.
@export var darkness_shader: Shader

## Ist die Dunkelheit zu sehen (Debug)?
var is_darkness_enabled: bool = true

var _config: ArchivistDarknessVisualConfig = null
var _rules: ArchivistDarknessConfig = null
var _material: ShaderMaterial = ShaderMaterial.new()
var _lights: DarknessLights = null
var _circles: PackedVector3Array = PackedVector3Array()
var _arena_size: Vector2 = Vector2.ZERO
var _hint_rect: Rect2 = Rect2()
var _elapsed_ms: float = 0.0
var _shows_solution: bool = false

@onready var _overlay: Node2D = %DarknessOverlay


func setup(config: ArchivistDarknessVisualConfig, rules: ArchivistDarknessConfig) -> void:
	_config = config
	_rules = rules
	_material.shader = darkness_shader
	_material.set_shader_parameter(&"soft_edge", config.soft_edge)
	_overlay.material = _material if rules.use_shader else null
	_overlay.draw.connect(_draw_overlay)


## Ein Frame: der Stand der Laternen (`null` = keine Dunkelheit), die Lichtkreise und das leuchtende
## Runenfeld (leer = keines). Mit eingeblendeter Lösung ist es nur halbdunkel.
func show_lights(
	lights: DarknessLights,
	circles: PackedVector3Array,
	lit_rune: Rect2,
	arena_size: Vector2,
	delta_ms: float,
	shows_solution: bool
) -> void:
	if lights != _lights:
		_elapsed_ms = 0.0
	_lights = lights
	_circles = circles
	_arena_size = arena_size
	_elapsed_ms += delta_ms
	_shows_solution = shows_solution
	visible = lights != null
	var is_hidden := not DarknessLights.is_lit(lit_rune.get_center(), circles)
	_hint_rect = lit_rune if lit_rune.has_area() and is_hidden else Rect2()
	_send_lights()
	queue_redraw()
	_overlay.queue_redraw()


func clear() -> void:
	_lights = null
	visible = false


## Wie dunkel es außerhalb der Lichter ist (0 bis 1).
func get_darkness_alpha() -> float:
	if _lights == null or not is_darkness_enabled:
		return 0.0
	var is_half := _shows_solution or not _rules.use_shader
	var alpha := _rules.fallback_alpha if is_half else _rules.darkness_alpha
	return alpha * clampf(_elapsed_ms / _config.fade_ms, 0.0, 1.0)


func get_circles() -> PackedVector3Array:
	return _circles


## Das Runenfeld, das außerhalb des Lichts schimmert; leer = keines.
func get_hint_rect() -> Rect2:
	return _hint_rect


## Die erloschenen Laternen, die in der Dunkelheit schwach glimmen.
func get_glowing_lanterns() -> Array[int]:
	var glowing: Array[int] = []
	if get_darkness_alpha() <= 0.0:
		return glowing
	for lantern in _lights.get_count():
		if not _lights.is_burning(lantern):
			glowing.append(lantern)
	return glowing


## Der Shader erwartet immer alle Plätze.
func _send_lights() -> void:
	var padded := _circles.duplicate()
	var count := mini(padded.size(), SHADER_LIGHTS)
	padded.resize(SHADER_LIGHTS)
	_material.set_shader_parameter(&"lights", padded)
	_material.set_shader_parameter(&"light_count", count)


## Die Laternen; sie liegen unter der Dunkelheit.
func _draw() -> void:
	if _lights == null:
		return
	for lantern in _lights.get_count():
		_draw_lantern(lantern)


func _draw_lantern(lantern: int) -> void:
	var is_burning := _lights.is_burning(lantern)
	var sheet := _config.lit_sheet if is_burning else _config.unlit_sheet
	var frame_count := floori(float(sheet.get_width()) / _config.frame_size.x)
	var frame := floori(_elapsed_ms / 1000.0 * _config.fps) % frame_count
	var center := _lights.get_center(lantern)
	var source := Rect2(Vector2(frame * _config.frame_size.x, 0), _config.frame_size)
	draw_texture_rect_region(sheet, _get_lantern_rect(lantern), source)
	if not is_burning:
		return
	draw_arc(
		center,
		_config.ring_radius,
		-PI / 2.0,
		-PI / 2.0 + TAU * _lights.get_burn_share(lantern),
		48,
		_config.ring_color,
		_config.ring_width
	)


func _get_lantern_rect(lantern: int) -> Rect2:
	var size := Vector2(_config.frame_size) * _config.scale
	return Rect2(_lights.get_center(lantern) - size / 2.0, size)


## Über die Arena hinaus, damit beim Kamerawackeln kein heller Rand entsteht.
func _draw_overlay() -> void:
	if _lights == null:
		return
	var color := _config.darkness_color
	color.a = get_darkness_alpha()
	_overlay.draw_rect(Rect2(Vector2.ZERO, _arena_size).grow(_arena_size.x), color)
	# Auf der Dunkelheit; in einem Lichtkreis blendet der Shader auch das Glimmen aus.
	var glow := _config.glow_color
	glow.a *= clampf(_elapsed_ms / _config.fade_ms, 0.0, 1.0)
	var source := Rect2(Vector2.ZERO, _config.frame_size)
	for lantern in get_glowing_lanterns():
		_overlay.draw_texture_rect_region(
			_config.unlit_sheet, _get_lantern_rect(lantern), source, glow
		)
