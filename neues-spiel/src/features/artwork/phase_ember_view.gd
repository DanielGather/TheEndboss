class_name PhaseEmberView
extends Node2D
## Die Optik der Phasenglut (PRD Schmiede-Kunstwerke 3, Runde 3; rundere Optik mit Daniel vom
## 15.11.2026): Jede Spur ist eine Kette weicher, pulsierender Glutpunkte, um ihr Ende brennt der
## Boden als weiches Glühen mit wandernden Flecken und welligem Rand. Aus beiden steigen Flammen
## (`CPUParticles2D`), am Ziel blitzt die Explosion als Ring mit Funkenstoß. Die Spuren kommen aus
## der Domain (`PhaseEmber`), hier wird nur gezeichnet. Sitzt im Ursprung der Welt, additiv.

## Punkte des Bodenrands und des Explosionsrings (mehr = runder).
const GROUND_POINTS: int = 64
## Abstand der Glutpunkte der Spur als Anteil von `trail_radius`.
const TRAIL_SPACING_SHARE: float = 0.6
## Wandernde Glutflecken auf dem Boden.
const GROUND_PATCHES: int = 7
## Kantenlänge der Verlaufs-Textur der Glutpunkte in Pixeln.
const SOFT_DOT_SIZE_PX: int = 128
## So lange in Millisekunden wachsen Spur und Boden nach dem Blink auf volle Größe.
const GROW_MS: float = 200.0
## Lebensdauer einer Flamme in Sekunden.
const FLAME_LIFETIME_S: float = 0.7
## Abstand der Startpunkte der Flammen entlang der Spur, in Einheiten.
const FLAME_SPACING: float = 12.0

var _def: PhaseEmberEffectDef
var _phase: PhaseEmber
var _burst: CPUParticles2D = null
var _flash_ms: float = 0.0
var _flash_center: Vector2 = Vector2.ZERO
var _time_ms: float = 0.0
var _soft_dot: GradientTexture2D = null
## Flammen je Blink: der Knoten und ab wann (eigene Uhr) er aufhört zu sprühen und verschwindet.
var _flames: Array[CPUParticles2D] = []
var _flame_stop_ms: Array[float] = []


static func create(def: PhaseEmberEffectDef, phase: PhaseEmber) -> PhaseEmberView:
	var view := PhaseEmberView.new()
	view.name = "PhaseEmberView"
	view._def = def
	view._phase = phase
	view.material = _additive_material()
	view._burst = view._build_burst()
	view._soft_dot = _build_soft_dot()
	return view


## Ein Blink von `start` nach `end`: Explosion am Ziel, Flammen auf Spur und Boden.
func on_blink(start: Vector2, end: Vector2) -> void:
	_flash_ms = _def.explosion_flash_ms
	_flash_center = end
	if _burst != null:
		_burst.position = end
		_burst.restart()
	if _def.trail_flame_count > 0:
		var trail_flames := _build_flames(_def.trail_flame_count)
		trail_flames.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
		trail_flames.emission_points = _points_along(start, end)
		_add_flames(trail_flames)
	if _def.ground_flame_count > 0:
		var ground_flames := _build_flames(_def.ground_flame_count)
		ground_flames.position = end
		ground_flames.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		ground_flames.emission_sphere_radius = _def.ground_radius * 0.85
		_add_flames(ground_flames)


## Ein Bild: Der Blitz verglimmt, Flammen hören nach der Brenndauer auf und verschwinden danach.
func advance(delta_ms: float) -> void:
	_time_ms += delta_ms
	_flash_ms = maxf(0.0, _flash_ms - delta_ms)
	for index in range(_flames.size() - 1, -1, -1):
		var stop_ms := _flame_stop_ms[index]
		if _time_ms >= stop_ms:
			_flames[index].emitting = false
		if _time_ms >= stop_ms + FLAME_LIFETIME_S * 1000.0:
			_flames[index].queue_free()
			_flames.remove_at(index)
			_flame_stop_ms.remove_at(index)
	queue_redraw()


## Wie viele Flammen-Knoten gerade leben (für Tests).
func get_flame_count() -> int:
	return _flames.size()


func _add_flames(flames: CPUParticles2D) -> void:
	add_child(flames)
	_flames.append(flames)
	_flame_stop_ms.append(_time_ms + _def.trail_duration_ms)


func _draw() -> void:
	var time_s := _time_ms / 1000.0
	for trail in _phase.get_trails():
		var fade := 1.0 - _phase.get_burn_progress(trail)
		var grow := clampf(trail.age_ms / GROW_MS, 0.0, 1.0)
		_draw_ground(trail.end, _def.ground_radius * grow, fade, time_s)
		_draw_trail(trail.start, trail.end, _def.trail_radius * grow, fade, time_s)
	if _flash_ms > 0.0:
		_draw_flash()


## Die Spur: eine Kette weicher Glutpunkte, die einzeln pulsieren.
func _draw_trail(start: Vector2, end: Vector2, radius: float, fade: float, time_s: float) -> void:
	if radius <= 0.0:
		return
	var count := maxi(1, ceili(start.distance_to(end) / (radius * TRAIL_SPACING_SHARE)))
	var color := _def.trail_color
	color.a *= fade * 0.55
	for index in count + 1:
		var pulse := 0.8 + 0.25 * sin(time_s * 7.0 + index * 0.9)
		_draw_soft_dot(start.lerp(end, float(index) / count), radius * 1.6 * pulse, color)


## Der Boden: ein weiches Glühen, darin wandernde Glutflecken, außen ein sanft welliger Rand, der
## zeigt, wie weit er brennt.
func _draw_ground(center: Vector2, radius: float, fade: float, time_s: float) -> void:
	if radius <= 0.0:
		return
	var color := _def.trail_color
	color.a *= fade * 0.6
	_draw_soft_dot(center, radius * 1.15, color)
	var patch_color := color
	patch_color.a *= 0.8
	for index in GROUND_PATCHES:
		var angle := TAU * index / GROUND_PATCHES + time_s * 0.6
		var distance := radius * (0.45 + 0.1 * sin(time_s * 3.0 + index))
		var pulse := 0.85 + 0.2 * sin(time_s * 5.0 + index * 1.7)
		_draw_soft_dot(
			center + Vector2.from_angle(angle) * distance, radius * 0.5 * pulse, patch_color
		)
	var rim := _def.trail_color
	rim.a *= fade * 0.5
	var points := PackedVector2Array()
	for index in GROUND_POINTS + 1:
		var angle := TAU * index / GROUND_POINTS
		var wobble := (
			1.0 + 0.03 * sin(angle * 3.0 + time_s * 2.0) + 0.02 * sin(angle * 5.0 - time_s * 3.0)
		)
		points.append(center + Vector2.from_angle(angle) * radius * wobble)
	draw_polyline(points, rim, 3.0, true)


## Die Explosion: ein Ring, der aufgeht und verblasst.
func _draw_flash() -> void:
	var progress := 1.0 - _flash_ms / _def.explosion_flash_ms
	var color := _def.explosion_color
	color.a *= 1.0 - progress * progress
	var radius := _def.explosion_radius * (0.3 + 0.7 * progress)
	for layer in 4:
		var layer_color := color
		layer_color.a *= 1.0 - layer * 0.22
		draw_arc(
			_flash_center,
			maxf(radius - layer * 10.0, 1.0),
			0.0,
			TAU,
			GROUND_POINTS * 2,
			layer_color,
			_def.trail_radius * (1.0 - layer * 0.2),
			true
		)


## Ein weicher, runder Glutpunkt: die Verlaufs-Textur, getönt, auf `radius` gestreckt.
func _draw_soft_dot(center: Vector2, radius: float, color: Color) -> void:
	var half := Vector2(radius, radius)
	draw_texture_rect(_soft_dot, Rect2(center - half, half * 2.0), false, color)


## Ein runder Verlauf von hell in der Mitte zu durchsichtig am Rand (ohne Stufen).
static func _build_soft_dot() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.45, Color(1.0, 1.0, 1.0, 0.55))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = SOFT_DOT_SIZE_PX
	texture.height = SOFT_DOT_SIZE_PX
	return texture


## Startpunkte der Flammen entlang der Spur (Welt-Koordinaten, der Knoten sitzt im Ursprung).
func _points_along(start: Vector2, end: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := maxi(1, ceili(start.distance_to(end) / FLAME_SPACING))
	for step in steps + 1:
		points.append(start.lerp(end, float(step) / steps))
	return points


func _build_flames(count: int) -> CPUParticles2D:
	var flames := CPUParticles2D.new()
	flames.amount = count
	flames.lifetime = FLAME_LIFETIME_S
	flames.local_coords = false
	flames.direction = Vector2.UP
	flames.spread = 25.0
	flames.gravity = Vector2(0.0, -70.0)
	flames.initial_velocity_min = 20.0
	flames.initial_velocity_max = 55.0
	flames.scale_amount_min = 3.0
	flames.scale_amount_max = 7.0
	flames.material = _additive_material()
	flames.color_ramp = _fade_out(_def.flame_color)
	return flames


func _build_burst() -> CPUParticles2D:
	if _def.explosion_particle_count <= 0:
		return null
	var expand_s := _def.explosion_flash_ms / 1000.0
	var burst := CPUParticles2D.new()
	burst.amount = _def.explosion_particle_count
	burst.lifetime = expand_s * 1.5
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.emitting = false
	burst.local_coords = false
	burst.spread = 180.0
	burst.gravity = Vector2.ZERO
	burst.initial_velocity_min = _def.explosion_radius / expand_s * 0.6
	burst.initial_velocity_max = _def.explosion_radius / expand_s
	burst.damping_min = _def.explosion_radius * 0.6
	burst.damping_max = _def.explosion_radius
	burst.scale_amount_min = 3.0
	burst.scale_amount_max = 6.0
	burst.material = _additive_material()
	burst.color_ramp = _fade_out(_def.explosion_color)
	add_child(burst)
	return burst


static func _fade_out(color: Color) -> Gradient:
	var fade := Gradient.new()
	fade.set_color(0, color)
	var transparent := color
	transparent.a = 0.0
	fade.set_color(1, transparent)
	return fade


static func _additive_material() -> CanvasItemMaterial:
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return additive
