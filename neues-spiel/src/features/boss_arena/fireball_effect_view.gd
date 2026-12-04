class_name FireballEffectView
extends Node2D
## Der Feuerball aus Godot-Effekten (`FireballEffectLookConfig`): ein heller Kern mit weichem,
## flackerndem Glühen (additiv gezeichnet) und eine Funkenspur (`CPUParticles2D`, bleibt in der
## Welt zurück). Ein Sonnenfeuer hat dazu einen rotierenden Strahlenkranz. Der Knoten hängt am
## Geschoss, das in Flugrichtung gedreht ist: Die Spur fliegt nach hinten (lokal nach links). Alle
## Maße wachsen mit `size_scale` (Sonnenfeuer, Glutkern, Splitter).

var _look: FireballEffectLookConfig = null
var _size_scale: float = 1.0
var _brightness: float = 1.0
var _is_sunfire: bool = false
var _time_s: float = 0.0
var _trail: CPUParticles2D = null


## Der Feuerball mit dieser Darstellung, `size_scale` und `brightness` aus dem Feuerball der Domain.
## Ohne `with_trail` fehlt die Funkenspur (viele Geschosse in der Luft, `ElementConfig`).
static func create(
	look: FireballEffectLookConfig,
	size_scale: float,
	brightness: float,
	is_sunfire: bool,
	with_trail: bool = true
) -> FireballEffectView:
	var view := FireballEffectView.new()
	view.name = "EffectView"
	view._look = look
	view._size_scale = size_scale
	view._brightness = brightness
	view._is_sunfire = is_sunfire
	view.material = additive_material()
	if with_trail:
		view._trail = view._build_trail()
		view.add_child(view._trail)
	return view


## Ein Material, das additiv zeichnet (Licht addiert sich, wie bei Feuer).
static func additive_material() -> CanvasItemMaterial:
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return additive


## Ein Verlauf von einer Farbe zur anderen über die Lebenszeit eines Funken.
static func fade_ramp(start_color: Color, end_color: Color) -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, start_color)
	ramp.set_color(1, end_color)
	return ramp


func is_sunfire() -> bool:
	return _is_sunfire


## Die Funkenspur, oder `null` ohne Spur.
func get_trail() -> CPUParticles2D:
	return _trail


func _process(delta: float) -> void:
	_time_s += delta
	queue_redraw()


func _build_trail() -> CPUParticles2D:
	var trail := CPUParticles2D.new()
	trail.amount = _look.trail_amount
	trail.lifetime = _look.trail_lifetime_s
	trail.local_coords = false
	trail.direction = Vector2.LEFT
	trail.spread = _look.trail_spread_deg
	trail.gravity = Vector2.ZERO
	trail.initial_velocity_min = _look.trail_speed * 0.5
	trail.initial_velocity_max = _look.trail_speed
	trail.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = _look.core_radius * _size_scale
	trail.scale_amount_min = _look.trail_size_min * _size_scale
	trail.scale_amount_max = _look.trail_size_max * _size_scale
	trail.color_ramp = fade_ramp(_look.trail_start_color, _look.trail_end_color)
	trail.material = additive_material()
	return trail


func _draw() -> void:
	var flicker := 1.0 + _look.flicker_amount * sin(_time_s * TAU * _look.flicker_per_s)
	var glow_radius := _look.glow_radius * _size_scale * flicker
	if _is_sunfire:
		_draw_corona(glow_radius)
	for layer in _look.glow_layers:
		var layer_color := _look.glow_color
		layer_color.a = _look.glow_color.a * _brightness / _look.glow_layers
		draw_circle(
			Vector2.ZERO, glow_radius * (1.0 - float(layer) / _look.glow_layers), layer_color
		)
	draw_circle(Vector2.ZERO, _look.core_radius * _size_scale, _look.core_color)


## Der Strahlenkranz eines Sonnenfeuers: Strahlen gleichmäßig um den Kern, die sich drehen.
func _draw_corona(glow_radius: float) -> void:
	var spin := deg_to_rad(_look.sunfire_spin_deg_per_s) * _time_s
	var ray_length := glow_radius * _look.sunfire_ray_length
	for ray_index in _look.sunfire_ray_count:
		var angle := spin + TAU * ray_index / _look.sunfire_ray_count
		var direction := Vector2(cos(angle), sin(angle))
		draw_line(
			direction * glow_radius * 0.5,
			direction * ray_length,
			_look.sunfire_ray_color,
			_look.sunfire_ray_width * _size_scale
		)
