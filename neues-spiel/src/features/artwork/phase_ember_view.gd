class_name PhaseEmberView
extends Node2D
## Die Optik der Phasenglut (PRD Schmiede-Kunstwerke 3, Runde 3; rundere Optik mit Daniel vom
## 15.11.2026): Jede Spur ist eine glühende Kapsel mit runden Enden und flackerndem Rand, um ihr
## Ende brennt der Boden als weiche Scheibe mit welligem Rand. Aus beiden steigen Flammen
## (`CPUParticles2D`), am Ziel blitzt die Explosion als Ring mit Funkenstoß. Die Spuren kommen aus
## der Domain (`PhaseEmber`), hier wird nur gezeichnet. Sitzt im Ursprung der Welt, additiv.

## Punkte eines Halbkreises der Kapsel und des Bodens (mehr = runder).
const ARC_POINTS: int = 16
const GROUND_POINTS: int = 48
## Schichten des weichen Glühens (mehr = weicher).
const GLOW_LAYERS: int = 5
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
		_draw_capsule(trail.start, trail.end, _def.trail_radius * grow, fade, time_s)
	if _flash_ms > 0.0:
		_draw_flash()


## Die Spur: weiche Schichten einer Kapsel, deren Rand wie Flammen flackert.
func _draw_capsule(start: Vector2, end: Vector2, radius: float, fade: float, time_s: float) -> void:
	if radius <= 0.0:
		return
	for layer in GLOW_LAYERS:
		var share := 1.0 - float(layer) / GLOW_LAYERS
		var color := _def.trail_color
		color.a *= fade / GLOW_LAYERS * 1.6
		var points := _capsule_points(start, end, radius * (0.35 + 0.85 * share), time_s, layer)
		draw_colored_polygon(points, color)


## Der Boden: eine Scheibe mit welligem Rand, innen heller.
func _draw_ground(center: Vector2, radius: float, fade: float, time_s: float) -> void:
	if radius <= 0.0:
		return
	for layer in GLOW_LAYERS:
		var share := 1.0 - float(layer) / GLOW_LAYERS
		var color := _def.trail_color
		color.a *= fade / GLOW_LAYERS * 1.2
		var points := PackedVector2Array()
		for index in GROUND_POINTS:
			var angle := TAU * index / GROUND_POINTS
			var wobble := (
				1.0
				+ 0.06 * sin(time_s * 5.0 + index * 1.7 + layer)
				+ 0.04 * sin(time_s * 9.0 + index)
			)
			points.append(center + Vector2.from_angle(angle) * radius * share * wobble)
		draw_colored_polygon(points, color)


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
			_def.trail_radius * (1.0 - layer * 0.2)
		)


## Die Umrisspunkte einer Kapsel um die Strecke `start`–`end` mit flackerndem Radius.
func _capsule_points(
	start: Vector2, end: Vector2, radius: float, time_s: float, layer: int
) -> PackedVector2Array:
	var direction := (end - start).normalized() if start != end else Vector2.RIGHT
	var base_angle := direction.angle()
	var points := PackedVector2Array()
	for side in 2:
		var cap_center := end if side == 0 else start
		var start_angle := base_angle - PI / 2.0 + side * PI
		for index in ARC_POINTS + 1:
			var angle := start_angle + PI * index / ARC_POINTS
			var wobble := 1.0 + 0.12 * sin(time_s * 11.0 + index * 1.3 + side * 2.0 + layer)
			points.append(cap_center + Vector2.from_angle(angle) * radius * wobble)
	return points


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
