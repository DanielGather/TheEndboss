class_name ArtworkActives
extends Node2D
## Die Kunstwerke der Schmiede mit eigener Wirkung im Kampf (PRD Schmiede-Kunstwerke 3): Glutorbit
## und Rachefeuer treffen Gegner, Hitzestau lässt die Figur glühen (den Schaden rechnet
## `ArtworkOffense`). Ein Baustein für Dungeon und Boss-Kampf, damit beide nur wenige Zeilen
## dazubekommen: Die Szene ruft jedes Bild `advance` und wendet die gelieferten Treffer an, und
## meldet mit `on_player_damaged`, dass die Figur Schaden genommen hat. Gezeichnet wird in
## Welt-Koordinaten (der Knoten sitzt im Ursprung der Welt), additiv, damit es leuchtet; Funken und
## Glutspuren sind `CPUParticles2D`. Alle Farben und Mengen stehen in den Effekt-Configs.

## Rachefeuer möchte die Kamera wackeln lassen (Stärke in Pixeln, Dauer in Millisekunden).
signal shake_requested(shake_px: float, shake_ms: float)

## Wie viele Schichten das weiche Glühen hat (mehr = weicher).
const GLOW_LAYERS: int = 6
## So viele Punkte hat ein gezeichneter Ring.
const RING_POINTS: int = 96

var _offense: ArtworkOffense = ArtworkOffense.new()
var _heat_def: HeatBuildUpEffectDef = null
var _heat_embers: CPUParticles2D = null
var _orbit_def: EmberOrbitEffectDef = null
var _orbit: EmberOrbit = null
var _orbit_trails: Array[CPUParticles2D] = []
var _ring_def: RetaliationRingEffectDef = null
var _ring: RetaliationRing = null
var _ring_burst: CPUParticles2D = null
var _player_position: Vector2 = Vector2.ZERO
var _target_positions: Dictionary[String, Vector2] = {}
var _time_s: float = 0.0


## Der Baustein für die Effekte dieses Sets. `offense` ist die Schadens-Rechnung des Laufs (sie
## hält den Hitzestau).
static func create(effect_set: ArtworkEffectSet, offense: ArtworkOffense) -> ArtworkActives:
	var actives := ArtworkActives.new()
	actives.name = "ArtworkActives"
	actives._offense = offense
	actives.material = _additive_material()
	for effect in effect_set.get_effects():
		if effect is HeatBuildUpEffectDef:
			actives._setup_heat(effect)
		elif effect is EmberOrbitEffectDef:
			actives._setup_orbit(effect)
		elif effect is RetaliationRingEffectDef:
			actives._setup_ring(effect)
	return actives


## Die Ziele des Boss-Kampfs als Kandidaten (die ID als Text).
static func to_candidates(targets: Array[CombatTarget]) -> Array[TargetCandidate]:
	var candidates: Array[TargetCandidate] = []
	for target in targets:
		candidates.append(
			TargetCandidate.create(
				str(target.target_id), target.hitbox.center, target.hitbox.radius
			)
		)
	return candidates


## Ein Bild: Steine und Ring bewegen sich und treffen Gegner. `hit_damage` ist der Treffer-Schaden
## des Feuerballs (Regel 9). Gibt die Treffer dieses Bildes zurück.
func advance(
	delta_ms: float, player_position: Vector2, targets: Array[TargetCandidate], hit_damage: float
) -> Array[AbilityHit]:
	_time_s += delta_ms / 1000.0
	_player_position = player_position
	_target_positions.clear()
	for target in targets:
		_target_positions[target.id] = target.position
	var hits: Array[AbilityHit] = []
	if _orbit != null:
		var orbit_ids := _orbit.advance(delta_ms, player_position, targets)
		hits.append_array(
			_build_hits(
				orbit_ids, hit_damage, _orbit_def.damage_percent, _orbit_def.lifesteal_coefficient
			)
		)
	if _ring != null:
		var ring_ids := _ring.advance(delta_ms, targets)
		hits.append_array(
			_build_hits(
				ring_ids, hit_damage, _ring_def.damage_percent, _ring_def.lifesteal_coefficient
			)
		)
	_update_particles()
	queue_redraw()
	return hits


## Die Figur hat Schaden genommen und steht jetzt bei `hp_fraction` ihres Lebens: Hitzestau fällt
## auf 0, Rachefeuer startet einen Ring, wenn eine Schwelle unterschritten ist.
func on_player_damaged(hp_fraction: float) -> void:
	_offense.on_player_damaged()
	if _ring == null or not _ring.trigger(_player_position, hp_fraction):
		return
	if _ring_burst != null:
		_ring_burst.position = _player_position
		_ring_burst.restart()
	shake_requested.emit(_ring_def.shake_px, _ring_def.shake_ms)


## Wo dieses Ziel im letzten Bild stand (für die Schadenszahl).
func get_target_position(target_id: String) -> Vector2:
	return _target_positions.get(target_id, _player_position)


## Hat das Set einen der Effekte dieses Bausteins?
func has_any() -> bool:
	return _heat_def != null or _orbit != null or _ring != null


## Läuft gerade ein Ring des Rachefeuers?
func is_ring_active() -> bool:
	return _ring != null and _ring.is_active()


func _setup_heat(def: HeatBuildUpEffectDef) -> void:
	_heat_def = def
	_heat_embers = _build_particles(def.ember_count, 0.9, def.ember_color)
	_heat_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_heat_embers.emission_sphere_radius = def.glow_radius * 0.5
	_heat_embers.direction = Vector2.UP
	_heat_embers.spread = 35.0
	_heat_embers.gravity = Vector2(0.0, -40.0)
	_heat_embers.initial_velocity_min = 30.0
	_heat_embers.initial_velocity_max = 70.0
	_heat_embers.emitting = false
	add_child(_heat_embers)


func _setup_orbit(def: EmberOrbitEffectDef) -> void:
	_orbit_def = def
	_orbit = EmberOrbit.create(def)
	for _stone in def.stone_count:
		var trail := _build_particles(def.trail_particle_count, 0.35, def.stone_color)
		trail.spread = 180.0
		trail.initial_velocity_max = 12.0
		trail.scale_amount_min = def.stone_radius * 0.25
		trail.scale_amount_max = def.stone_radius * 0.45
		add_child(trail)
		_orbit_trails.append(trail)


func _setup_ring(def: RetaliationRingEffectDef) -> void:
	_ring_def = def
	_ring = RetaliationRing.create(def)
	if def.burst_particle_count <= 0:
		return
	var expand_s := def.expand_ms / 1000.0
	_ring_burst = _build_particles(def.burst_particle_count, expand_s * 1.3, def.burst_color)
	_ring_burst.one_shot = true
	_ring_burst.explosiveness = 1.0
	_ring_burst.emitting = false
	_ring_burst.spread = 180.0
	_ring_burst.initial_velocity_min = def.max_radius / expand_s * 0.7
	_ring_burst.initial_velocity_max = def.max_radius / expand_s
	_ring_burst.damping_min = def.max_radius * 0.6
	_ring_burst.damping_max = def.max_radius
	_ring_burst.scale_amount_min = 3.0
	_ring_burst.scale_amount_max = 6.0
	add_child(_ring_burst)


## Funken, die in der Welt zurückbleiben (`local_coords` aus: eine Spur), additiv, von der Farbe
## ins Durchsichtige.
func _build_particles(count: int, lifetime_s: float, color: Color) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.amount = count
	particles.lifetime = lifetime_s
	particles.local_coords = false
	particles.gravity = Vector2.ZERO
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 4.0
	particles.material = _additive_material()
	var fade := Gradient.new()
	fade.set_color(0, color)
	var transparent := color
	transparent.a = 0.0
	fade.set_color(1, transparent)
	particles.color_ramp = fade
	return particles


static func _additive_material() -> CanvasItemMaterial:
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return additive


func _update_particles() -> void:
	if _heat_embers != null:
		_heat_embers.position = _player_position
		_heat_embers.emitting = _offense.get_heat_fraction() >= _heat_def.embers_from_fraction
	if _orbit != null:
		var stones := _orbit.get_stone_positions(_player_position)
		for stone_index in _orbit_trails.size():
			_orbit_trails[stone_index].position = stones[stone_index]


func _build_hits(
	target_ids: Array[String], hit_damage: float, damage_percent: float, lifesteal: float
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for target_id in target_ids:
		var hit := AbilityHit.create(target_id, hit_damage * damage_percent / 100.0)
		hit.lifesteal_coefficient = lifesteal
		hits.append(hit)
	return hits


func _draw() -> void:
	if _heat_def != null:
		var fraction := _offense.get_heat_fraction()
		if fraction > 0.0:
			# Bei voller Hitze pulsiert das Glühen leicht.
			var pulse := 1.0 + 0.08 * sin(_time_s * 6.0) * fraction
			_draw_glow(
				_player_position, _heat_def.glow_radius * pulse, _heat_def.glow_color, fraction
			)
	if _orbit != null:
		for stone in _orbit.get_stone_positions(_player_position):
			var glow_radius := _orbit_def.stone_radius * _orbit_def.glow_scale
			_draw_glow(stone, glow_radius, _orbit_def.stone_color, 0.8)
			draw_circle(stone, _orbit_def.stone_radius * 0.55, Color(1.0, 0.95, 0.8, 1.0))
	if _ring != null and _ring.is_active():
		_draw_ring()


## Ein weiches Glühen: Kreise von außen nach innen, die sich additiv aufhellen.
func _draw_glow(center: Vector2, radius: float, color: Color, strength: float) -> void:
	for layer in GLOW_LAYERS:
		var layer_color := color
		layer_color.a = color.a * strength / GLOW_LAYERS
		draw_circle(center, radius * (1.0 - float(layer) / GLOW_LAYERS), layer_color)


## Der Ring: ein heller Rand mit weichem Saum nach innen, der beim Wachsen verblasst.
func _draw_ring() -> void:
	var progress := _ring.get_progress()
	var fade := 1.0 - progress * progress
	var radius := _ring.get_radius()
	var width := _ring_def.ring_width_px
	for layer in 4:
		var layer_color := _ring_def.ring_color
		layer_color.a *= fade * (1.0 - layer * 0.22)
		draw_arc(
			_ring.get_center(),
			maxf(radius - layer * width * 0.8, 1.0),
			0.0,
			TAU,
			RING_POINTS,
			layer_color,
			width * (1.0 - layer * 0.15)
		)
