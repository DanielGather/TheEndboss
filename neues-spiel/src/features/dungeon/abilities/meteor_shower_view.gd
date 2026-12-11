class_name MeteorShowerView
extends Node2D
## Die Meteore des Meteorschauers (`syncVisuals` in MeteorShowerController.ts in TheIdle), mit der
## Optik aus Godot-Effekten (PRD Fähigkeiten-Wandlung 6, Wunsch von Daniel vom 22.11.2026): Am
## Boden füllt sich ein pulsierender Warnkreis von innen, ein Schatten wächst. In der Luft fliegt
## ein glühender Meteor mit Funkenschweif schräg auf den Punkt und kommt genau beim Einschlag an.
## Der Einschlag blitzt, schickt einen Druckwellen-Ring, Funken und Brocken aus (`CPUParticles2D`)
## und lässt einen Brandfleck zurück, der verblasst; dazu ein kurzes Wackeln (`shake_requested`).
## Mit Blitz (Gewitterwolke, `use_look`) zieht statt des Meteors eine Gewitterwolke auf, aus der
## beim Einschlag ein gezackter Blitz in den Boden fährt; die Felder des Kraters knistern.
## Nur Optik: Zustände und Treffer entscheidet `MeteorShowerAbility` (`HazardZone`).


## Ein Blitz oder Brandfleck an einem Einschlagspunkt, mit seinem Alter.
class ImpactMark:
	extends RefCounted
	var position: Vector2
	var radius: float
	var age_s: float = 0.0

	static func create(mark_position: Vector2, mark_radius: float) -> ImpactMark:
		var mark := ImpactMark.new()
		mark.position = mark_position
		mark.radius = mark_radius
		return mark


## Ein Meteor ist eingeschlagen: Der Bildschirm soll kurz wackeln.
signal shake_requested(strength_px: float, duration_ms: float)

## Leuchtkreise des Glutstreifens (Darstellungsdetail, kein Spielwert: mehr = glatter).
const STREAK_STEPS: int = 24

## Farben, Deckkräfte, Strich und das Aussehen (`visuals`).
@export var config: MeteorShowerConfig

var _zones: Array[HazardZone] = []
var _warning_alpha_scale: float = 1.0
var _warning_tint: Color = Color(0, 0, 0, 0)
var _lava: Array[EmberPuddle] = []
## Die Warnzeit jedes Meteors, wie sie beim ersten Anblick noch übrig war (Nummer → ms).
var _warning_total_ms: Dictionary[int, float] = {}
var _impacted_ids: Dictionary[int, bool] = {}
var _trails: Dictionary[int, CPUParticles2D] = {}
var _flashes: Array[ImpactMark] = []
var _scorches: Array[ImpactMark] = []
var _time_s: float = 0.0
var _air: Node2D
var _glow: GradientTexture2D
var _look: FormElementLook = null


func _ready() -> void:
	z_index = config.visuals.ground_z_index
	_glow = GlowTexture.build(Color.WHITE)
	_air = Node2D.new()
	_air.z_as_relative = false
	_air.z_index = config.visuals.air_z_index
	_air.material = FireballEffectView.additive_material()
	add_child(_air)
	_air.draw.connect(_draw_air)


## Ab jetzt in diesem Element (`null` = Feuer, die Werte der Config).
func use_look(look: FormElementLook) -> void:
	_look = look
	_redraw()


func _process(delta: float) -> void:
	advance_effects(delta)


## Zeigt genau diese Meteore (die Liste ersetzt die vorige). Ein Meteor, der neu eingeschlagen ist,
## löst Blitz, Ring, Funken, Brocken, Brandfleck und Wackeln aus.
func show_zones(
	zones: Array[HazardZone],
	warning_alpha_scale: float = 1.0,
	warning_tint: Color = Color(0, 0, 0, 0)
) -> void:
	if zones.is_empty() and _zones.is_empty():
		return
	_zones = zones
	_warning_alpha_scale = warning_alpha_scale
	_warning_tint = warning_tint
	_track_zones()
	_redraw()


## Zeigt die Lavafelder des Glutkraters (glühend, mit pulsierenden Blasen; sie verblassen mit der
## verbleibenden Zeit).
func show_lava(puddles: Array[EmberPuddle]) -> void:
	if puddles.is_empty() and _lava.is_empty():
		return
	_lava = puddles.duplicate()
	queue_redraw()


func get_lava_count() -> int:
	return _lava.size()


## Lässt Blitze, Ringe und Brandflecken altern (läuft in `_process`, steht beim Pausieren).
func advance_effects(delta_s: float) -> void:
	_time_s += delta_s
	var visuals := _visuals()
	var flash_lifetime_s := maxf(visuals.flash_duration_s, visuals.shockwave_duration_s)
	_flashes = _aged(_flashes, delta_s, flash_lifetime_s)
	_scorches = _aged(_scorches, delta_s, visuals.scorch_duration_s)
	var has_effects := not _flashes.is_empty() or not _scorches.is_empty() or not _lava.is_empty()
	if not _zones.is_empty() or has_effects:
		_redraw()


func get_zone_count() -> int:
	return _zones.size()


## Die gezeigten Meteore (eine Kopie).
func get_zones() -> Array[HazardZone]:
	return _zones.duplicate()


## Die Farbe eines Meteors je Zustand (Warnung oder Einschlag).
func get_zone_color(zone: HazardZone) -> Color:
	if _look != null and zone.state == HazardZone.State.WARNING:
		return Color(_look.shower_warning_color, config.warning_alpha)
	if _look != null:
		return Color(_look.shower_active_color, config.active_alpha)
	if zone.state == HazardZone.State.WARNING:
		var warning := _warning_tint if _warning_tint.a > 0.0 else config.warning_color
		return Color(warning, config.warning_alpha)
	return Color(config.active_color, config.active_alpha)


## Wie weit die Warnung dieses Meteors ist, von 0 (gerade erschienen) bis 1 (Einschlag).
func get_warning_progress(zone: HazardZone) -> float:
	if zone.state != HazardZone.State.WARNING:
		return 1.0
	var total_ms: float = _warning_total_ms.get(zone.id, zone.remaining_ms)
	return clampf(1.0 - zone.remaining_ms / maxf(total_ms, 0.001), 0.0, 1.0)


## Wie viele Meteore gerade sichtbar vom Himmel fallen.
func get_falling_count() -> int:
	var count := 0
	for zone in _zones:
		if _is_falling(zone):
			count += 1
	return count


## Wie viele Einschläge gerade blitzen (Blitz und Ring).
func get_impact_count() -> int:
	return _flashes.size()


## Wie viele Brandflecken gerade zu sehen sind.
func get_scorch_count() -> int:
	return _scorches.size()


## Wie viele Funkenschweife gerade hinter fallenden Meteoren herziehen.
func get_trail_count() -> int:
	return _trails.size()


## Wo ein fallender Meteor bei diesem Fortschritt der Warnung ist: Er startet bei `impact + offset`,
## sobald der sichtbare Teil beginnt (`visible_fraction` vor dem Ende), wird schneller und kommt
## beim Fortschritt 1 genau am Einschlagspunkt an.
static func get_fall_position(
	impact: Vector2, offset: Vector2, progress: float, visible_fraction: float
) -> Vector2:
	var fall_t := clampf((progress - (1.0 - visible_fraction)) / visible_fraction, 0.0, 1.0)
	return impact + offset * (1.0 - fall_t * fall_t)


func _is_falling(zone: HazardZone) -> bool:
	return (
		zone.state == HazardZone.State.WARNING
		and get_warning_progress(zone) >= 1.0 - _visuals().fall_visible_fraction
	)


func _track_zones() -> void:
	var present: Dictionary[int, bool] = {}
	for zone in _zones:
		present[zone.id] = true
		if zone.state == HazardZone.State.WARNING:
			if not _warning_total_ms.has(zone.id):
				_warning_total_ms[zone.id] = zone.remaining_ms
			if _is_falling(zone) and not _has_cloud():
				_follow_with_trail(zone)
		elif not _impacted_ids.has(zone.id):
			_impacted_ids[zone.id] = true
			_retire_trail(zone.id)
			_spawn_impact(zone)
	for zone_id: int in _warning_total_ms.keys():
		if not present.has(zone_id):
			_warning_total_ms.erase(zone_id)
	for zone_id: int in _impacted_ids.keys():
		if not present.has(zone_id):
			_impacted_ids.erase(zone_id)
	for zone_id: int in _trails.keys():
		if not present.has(zone_id):
			_retire_trail(zone_id)


func _follow_with_trail(zone: HazardZone) -> void:
	var visuals := _visuals()
	var trail: CPUParticles2D = _trails.get(zone.id)
	if trail == null:
		var size := _size_scale(zone.radius)
		trail = CPUParticles2D.new()
		trail.amount = visuals.trail_amount
		trail.lifetime = visuals.trail_lifetime_s
		trail.local_coords = false
		trail.texture = _glow
		trail.direction = visuals.fall_offset.normalized()
		trail.spread = visuals.trail_spread_deg
		trail.gravity = Vector2.ZERO
		trail.initial_velocity_min = visuals.trail_speed * 0.5
		trail.initial_velocity_max = visuals.trail_speed
		trail.scale_amount_min = GlowTexture.get_scale_for_radius(
			visuals.trail_size_min * size / 2.0
		)
		trail.scale_amount_max = GlowTexture.get_scale_for_radius(
			visuals.trail_size_max * size / 2.0
		)
		trail.color_ramp = FireballEffectView.fade_ramp(
			visuals.trail_start_color, visuals.trail_end_color
		)
		trail.material = FireballEffectView.additive_material()
		_air.add_child(trail)
		_trails[zone.id] = trail
	trail.position = get_fall_position(
		zone.position,
		visuals.fall_offset,
		get_warning_progress(zone),
		visuals.fall_visible_fraction
	)
	trail.emitting = true


## Der Schweif hört auf zu sprühen; die letzten Funken verglühen, dann ist er weg.
func _retire_trail(zone_id: int) -> void:
	var trail: CPUParticles2D = _trails.get(zone_id)
	if trail == null:
		return
	_trails.erase(zone_id)
	trail.emitting = false
	get_tree().create_timer(trail.lifetime).timeout.connect(trail.queue_free)


func _spawn_impact(zone: HazardZone) -> void:
	var visuals := _visuals()
	_flashes.append(ImpactMark.create(zone.position, zone.radius))
	_scorches.append(ImpactMark.create(zone.position, zone.radius))
	shake_requested.emit(
		visuals.shake_px * minf(_size_scale(zone.radius), visuals.max_shake_scale), visuals.shake_ms
	)
	if _air.get_child_count() + 2 > visuals.max_particle_effects:
		return
	var size := _size_scale(zone.radius)
	if visuals.spark_count > 0:
		_start_burst(_build_sparks(visuals, size), zone.position)
	if visuals.debris_count > 0:
		_start_burst(_build_debris(visuals, size), zone.position)


func _build_sparks(visuals: MeteorShowerVisuals, size: float) -> CPUParticles2D:
	var sparks := _build_burst(
		visuals.spark_count, visuals.spark_speed * size, visuals.spark_lifetime_s
	)
	sparks.texture = _glow
	sparks.scale_amount_min = GlowTexture.get_scale_for_radius(visuals.spark_size_min * size / 2.0)
	sparks.scale_amount_max = GlowTexture.get_scale_for_radius(visuals.spark_size_max * size / 2.0)
	var faded_spark := visuals.spark_color
	faded_spark.a = 0.0
	sparks.color_ramp = FireballEffectView.fade_ramp(visuals.spark_color, faded_spark)
	sparks.material = FireballEffectView.additive_material()
	return sparks


func _build_debris(visuals: MeteorShowerVisuals, size: float) -> CPUParticles2D:
	var debris := _build_burst(
		visuals.debris_count, visuals.debris_speed * size, visuals.debris_lifetime_s
	)
	debris.scale_amount_min = visuals.debris_size_min * size
	debris.scale_amount_max = visuals.debris_size_max * size
	debris.angle_min = 0.0
	debris.angle_max = 360.0
	var faded_debris := visuals.debris_color
	faded_debris.a = 0.0
	debris.color_ramp = FireballEffectView.fade_ramp(visuals.debris_color, faded_debris)
	return debris


func _build_burst(count: int, speed: float, lifetime_s: float) -> CPUParticles2D:
	var burst := CPUParticles2D.new()
	burst.amount = count
	burst.lifetime = lifetime_s
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.local_coords = false
	burst.spread = 180.0
	burst.gravity = Vector2.ZERO
	burst.initial_velocity_min = speed * 0.4
	burst.initial_velocity_max = speed
	burst.damping_min = speed * 0.8
	burst.damping_max = speed * 1.6
	return burst


func _start_burst(burst: CPUParticles2D, at: Vector2) -> void:
	burst.position = at
	burst.finished.connect(burst.queue_free)
	_air.add_child(burst)
	burst.emitting = true


func _size_scale(radius: float) -> float:
	return radius / _visuals().size_reference_radius_px


func _aged(marks: Array[ImpactMark], delta_s: float, lifetime_s: float) -> Array[ImpactMark]:
	var kept: Array[ImpactMark] = []
	for mark in marks:
		mark.age_s += delta_s
		if mark.age_s < lifetime_s:
			kept.append(mark)
	return kept


func _redraw() -> void:
	queue_redraw()
	if _air != null:
		_air.queue_redraw()


func _draw() -> void:
	var visuals := _visuals()
	for scorch in _scorches:
		_draw_scorch(scorch, visuals)
	for puddle in _lava:
		_draw_lava(puddle, visuals)
	for zone in _zones:
		if zone.state == HazardZone.State.WARNING:
			_draw_warning(zone, visuals)
		else:
			_draw_strike(zone)


func _draw_scorch(scorch: ImpactMark, visuals: MeteorShowerVisuals) -> void:
	var fade := 1.0 - scorch.age_s / visuals.scorch_duration_s
	var radius := scorch.radius * visuals.scorch_radius_ratio
	var dark := visuals.scorch_color
	dark.a *= fade
	draw_circle(scorch.position, radius, dark)
	var ember := visuals.scorch_glow_color
	ember.a *= fade * fade * fade
	_draw_glow(self, scorch.position, radius * 0.8, ember)


## Ein Lavafeld: weiches Glühen in der Füllfarbe, glühender Rand und Blasen, die auf- und
## abschwellen.
func _draw_lava(puddle: EmberPuddle, visuals: MeteorShowerVisuals) -> void:
	var fade := puddle.get_remaining_fraction()
	var fill := puddle.spec.fill_color if _look == null else _look.field_fill_color
	fill.a *= fade
	_draw_glow(self, puddle.position, puddle.radius_px * 1.25, fill)
	draw_circle(puddle.position, puddle.radius_px * 0.85, Color(fill, fill.a * 0.6))
	var edge := puddle.spec.edge_color if _look == null else _look.field_edge_color
	edge.a *= fade
	if puddle.spec.edge_width_px > 0.0:
		draw_arc(
			puddle.position, puddle.radius_px, 0.0, TAU, 48, edge, puddle.spec.edge_width_px, true
		)
	for bubble in visuals.lava_bubble_count:
		var angle := TAU * bubble / visuals.lava_bubble_count + puddle.position.x * 0.01
		var swell := 0.5 * (1.0 + sin(_time_s * visuals.lava_bubble_hz * TAU + bubble * 1.7))
		var at := puddle.position + Vector2.from_angle(angle) * puddle.radius_px * 0.5
		var bubble_color := visuals.lava_bubble_color
		bubble_color.a *= fade * swell
		_draw_glow(self, at, puddle.radius_px * 0.18 * (0.6 + 0.4 * swell), bubble_color)
	if _has_cloud():
		LightningArcDrawing.draw_radial_arcs(
			self,
			puddle.position,
			0.0,
			puddle.radius_px,
			_look.field_arc_count,
			_time_s * 1000.0 + puddle.position.x,
			_look,
			fade
		)
	elif _look != null:
		IceCrystalDrawing.draw_rim_spikes(
			self,
			puddle.position,
			puddle.radius_px * 0.55,
			_look.field_crystal_count,
			_time_s * 1000.0 + puddle.position.x,
			_look,
			fade
		)
		IceCrystalDrawing.draw_sparkles(
			self,
			puddle.position,
			puddle.radius_px,
			_look.sparkle_count,
			_time_s * 1000.0,
			_look,
			fade
		)


func _draw_warning(zone: HazardZone, visuals: MeteorShowerVisuals) -> void:
	var progress := get_warning_progress(zone)
	var shadow := visuals.shadow_color
	shadow.a *= progress
	var shadow_ratio := lerpf(visuals.shadow_start_ratio, visuals.shadow_end_ratio, progress)
	draw_circle(zone.position, zone.radius * shadow_ratio, shadow)
	if progress > 0.0:
		draw_circle(
			zone.position,
			zone.radius * progress,
			Color(get_zone_color(zone), visuals.warning_fill_alpha * _warning_alpha_scale)
		)
	var pulse_hz := lerpf(visuals.warning_pulse_start_hz, visuals.warning_pulse_end_hz, progress)
	var wave := 0.5 * (1.0 + sin(TAU * pulse_hz * _time_s))
	var ring := get_zone_color(zone)
	ring.a *= (1.0 - visuals.warning_pulse_amount * wave) * _warning_alpha_scale
	draw_arc(zone.position, zone.radius, 0.0, TAU, 64, ring, config.warning_line_width_px, true)


## Der Einschlag: ein weiches Glühen in der Farbe des Einschlags, das schnell verblasst.
func _draw_strike(zone: HazardZone) -> void:
	var strike := get_zone_color(zone)
	strike.a *= clampf(zone.remaining_ms / zone.active_duration_ms, 0.0, 1.0)
	_draw_glow(self, zone.position, zone.radius * 1.15, strike)


## Fallende Meteore, Blitze und Ringe: auf der additiven Luft-Ebene über den Gegnern.
func _draw_air() -> void:
	var visuals := _visuals()
	for zone in _zones:
		if not _is_falling(zone):
			continue
		var at := get_fall_position(
			zone.position,
			visuals.fall_offset,
			get_warning_progress(zone),
			visuals.fall_visible_fraction
		)
		if _has_cloud():
			_draw_cloud(zone, visuals)
			continue
		_draw_streak(at, zone.radius, visuals)
		_draw_glow(_air, at, zone.radius * visuals.glow_radius_ratio, visuals.glow_color)
		_draw_glow(_air, at, zone.radius * visuals.core_radius_ratio, visuals.core_color)
		if _look != null:
			var spin := deg_to_rad(_look.hail_spin_deg_per_s) * _time_s + zone.id
			IceCrystalDrawing.draw_chunk(
				_air, at, zone.radius * _look.hail_chunk_ratio, spin, _look
			)
	for flash in _flashes:
		if _has_cloud():
			_draw_cloud_strike(flash, visuals)
		elif _look != null:
			var shatter_t := clampf(flash.age_s / visuals.shockwave_duration_s, 0.0, 1.0)
			IceCrystalDrawing.draw_shatter(_air, flash.position, flash.radius, shatter_t, _look)
		var flash_t := clampf(flash.age_s / visuals.flash_duration_s, 0.0, 1.0)
		if flash_t < 1.0:
			var flash_color := visuals.flash_color
			flash_color.a *= 1.0 - flash_t
			_draw_glow(_air, flash.position, flash.radius * visuals.flash_radius_ratio, flash_color)
		var wave_t := clampf(flash.age_s / visuals.shockwave_duration_s, 0.0, 1.0)
		if wave_t < 1.0:
			var eased := 1.0 - (1.0 - wave_t) * (1.0 - wave_t)
			var wave_ratio := lerpf(
				visuals.shockwave_start_ratio, visuals.shockwave_end_ratio, eased
			)
			var wave_color := visuals.shockwave_color
			wave_color.a *= 1.0 - wave_t
			_air.draw_arc(
				flash.position,
				flash.radius * wave_ratio,
				0.0,
				TAU,
				64,
				wave_color,
				visuals.shockwave_width_px * (1.0 - 0.6 * wave_t),
				true
			)


## Die Gewitterwolke über einem Einschlag: weiche Ballen am Startpunkt des Falls, die mit der
## Warnung dichter werden; kurz vor dem Einschlag zucken darin Entladungen.
func _draw_cloud(zone: HazardZone, visuals: MeteorShowerVisuals) -> void:
	var progress := get_warning_progress(zone)
	var sky := zone.position + visuals.fall_offset
	var radius := zone.radius * _look.cloud_radius_ratio
	for puff in _look.cloud_puff_count:
		var angle := TAU * puff / _look.cloud_puff_count + zone.id
		var offset := Vector2.from_angle(angle) * radius * 0.45
		var color := _look.cloud_color
		color.a *= progress
		_draw_glow(_air, sky + offset, radius * (0.55 + 0.1 * (puff % 2)), color)
	if progress > 1.0 - visuals.fall_visible_fraction * 0.5:
		LightningArcDrawing.draw_rim_arcs(
			_air, sky, radius * 0.4, _look.field_arc_count, _time_s * 1000.0, _look
		)


## Der Blitz aus der Wolke in den Einschlag: breit, gezackt, er verblasst mit dem Lichtblitz.
func _draw_cloud_strike(flash: ImpactMark, visuals: MeteorShowerVisuals) -> void:
	var flash_t := clampf(flash.age_s / visuals.flash_duration_s, 0.0, 1.0)
	if flash_t >= 1.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(flash.position.x), roundi(flash.position.y)))
	var points := LightningArcDrawing.jag(
		flash.position + visuals.fall_offset, flash.position, _look, rng
	)
	LightningArcDrawing.draw_bolt(
		_air,
		points,
		_look,
		(1.0 - flash_t) * LightningArcDrawing.get_alpha(_look),
		_look.strike_width_scale
	)


## Der Glutstreifen: Leuchtkreise hinter dem Meteor (gegen die Fallrichtung), kleiner und blasser.
func _draw_streak(at: Vector2, radius: float, visuals: MeteorShowerVisuals) -> void:
	var back := visuals.fall_offset.normalized() * radius * visuals.streak_length_ratio
	var steps := STREAK_STEPS
	for step in range(1, steps + 1):
		var share := float(step) / steps
		var color := visuals.streak_color
		color.a *= 1.0 - share
		_draw_glow(
			_air, at + back * share, radius * visuals.glow_radius_ratio * (1.0 - 0.7 * share), color
		)


## Blitz: Statt des Meteors zieht eine Gewitterwolke auf (Frost fällt als Hagelbrocken).
func _has_cloud() -> bool:
	return _look != null and _look.style == FormElementLook.Style.LIGHTNING


## Das Aussehen der Einschläge: das der Config, im anderen Element das des Looks.
func _visuals() -> MeteorShowerVisuals:
	return config.visuals if _look == null else _look.shower_visuals


## Ein weicher Leuchtkreis mit diesem Radius.
func _draw_glow(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	if radius <= 0.0 or color.a <= 0.0:
		return
	canvas.draw_texture_rect(
		_glow, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color
	)
