class_name FrostLanceGroundView
extends Node2D
## Die Optik der Frostlanzen-Formen am Boden (PRD Talentbäume der Zauber 8, Etappe 13a), Kind von
## `DungeonFireball` (Haupt- und gebundener Zauber): Eiswände und Eisringe des Gletschers wachsen
## aus dem Boden, schimmern (Shader `frost_ice_wall.gdshader`), werden vor dem Schmelzen
## durchsichtig und zerspringen dann in Eisbrocken; Kristalle der Frostsaat pulsieren, wo sie
## liegen; Frostkern und Frostkaskade platzen als Kältewelle mit Schneeflocken; die Reifbahn zieht
## Reif hinter der Lanze, der nach ihrem Ende vergeht. Folgt nur dem Stand der Domain
## (`FrostLanceGround`, Geschosse); Werte aus dem `FrostLanceLook`, „Blitzen verringern“ dämpft
## Schein und Welle. Nur Anzeige.

const ICE_SHADER: Shader = preload("res://src/features/spell_fx/frost_ice_wall.gdshader")
## Zacken einer Eiswand längs ihrer Länge (reine Zeichen-Auflösung).
const WALL_SEGMENTS: int = 9
## Höchstens so viele Eisbrocken und Schneeflocken gleichzeitig (Leistung).
const MAX_PARTICLES: int = 160

var _look: FrostLanceLook = null
var _walls: Dictionary[FrostLanceGround.IceWall, Polygon2D] = {}
var _crystals: Dictionary[FrostLanceGround.Crystal, Polygon2D] = {}
var _novas: Array[Nova] = []
var _trails: Array[RimeTrail] = []
var _particles: FxSparks = null
var _time_s: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Eine Kältewelle (Frostkern, Frostkaskade).
class Nova:
	var position: Vector2
	var radius_px: float
	var age_ms: float = 0.0


## Die Reifspur einer Lanze: von wo bis wo, ob die Lanze noch fliegt und wie lange die Spur danach
## noch vergeht.
class RimeTrail:
	var flight: FireballFlight
	var from: Vector2
	var to: Vector2
	var is_flying: bool = true
	var fade_left_ms: float = 0.0


static func create(look: FrostLanceLook) -> FrostLanceGroundView:
	var view := FrostLanceGroundView.new()
	view.name = "FrostLanceGround"
	view._look = look
	view._rng.randomize()
	view._particles = FxSparks.create(MAX_PARTICLES)
	view._particles.drag_per_s = 2.2
	return view


## Ein Bild: zeigt Wände, Ringe und Kristalle, die `ground` gerade hält, die neuen Kältewellen und
## die Reifspuren der fliegenden Lanzen `flights`; alles altert um `delta_ms`.
func show_ground(ground: FrostLanceGround, flights: Array[FireballFlight], delta_ms: float) -> void:
	_time_s += delta_ms / 1000.0
	_sync_walls(ground.get_walls())
	_sync_crystals(ground.get_crystals())
	for flash in ground.take_flashes():
		_add_nova(flash)
	_age_novas(delta_ms)
	_sync_trails(flights, delta_ms)
	_particles.advance(delta_ms)
	queue_redraw()


func get_wall_count() -> int:
	return _count_walls(false)


func get_ring_count() -> int:
	return _count_walls(true)


func get_crystal_count() -> int:
	return _crystals.size()


## Wie viele Kältewellen gerade laufen.
func get_flash_count() -> int:
	return _novas.size()


## Wie viele Reifspuren gerade zu sehen sind.
func get_trail_count() -> int:
	return _trails.size()


## Wie viele Eisbrocken und Schneeflocken gerade fliegen.
func get_shard_count() -> int:
	return _particles.get_count()


func _count_walls(rings: bool) -> int:
	var count := 0
	for wall: FrostLanceGround.IceWall in _walls:
		if (wall.mark.talents.ring_radius_px > 0.0) == rings:
			count += 1
	return count


func _sync_walls(walls: Array[FrostLanceGround.IceWall]) -> void:
	for wall: FrostLanceGround.IceWall in _walls.keys():
		if not walls.has(wall):
			_break(wall)
			_walls[wall].queue_free()
			_walls.erase(wall)
	for wall in walls:
		if not _walls.has(wall):
			_walls[wall] = _build_wall(wall)
			add_child(_walls[wall])
		var node := _walls[wall]
		var talents := wall.mark.talents
		var age_ms := talents.wall_duration_ms - wall.remaining_ms
		var grow := clampf(age_ms / _look.wall_grow_ms, 0.0, 1.0)
		node.scale = Vector2(1.0, grow) if talents.ring_radius_px <= 0.0 else Vector2.ONE * grow
		node.set_instance_shader_parameter(&"fade", _fade_of(wall.remaining_ms, _look.wall_fade_ms))


func _sync_crystals(crystals: Array[FrostLanceGround.Crystal]) -> void:
	for crystal: FrostLanceGround.Crystal in _crystals.keys():
		if not crystals.has(crystal):
			_crystals[crystal].queue_free()
			_crystals.erase(crystal)
	for crystal in crystals:
		if not _crystals.has(crystal):
			_crystals[crystal] = _build_crystal(crystal)
			add_child(_crystals[crystal])
		var node := _crystals[crystal]
		var pulse := 1.0 + 0.12 * sin(_time_s * _look.seed_pulse_per_s * TAU)
		node.scale = Vector2.ONE * pulse
		node.set_instance_shader_parameter(
			&"fade", _fade_of(crystal.remaining_ms, _look.wall_fade_ms)
		)


func _fade_of(remaining_ms: float, fade_ms: float) -> float:
	return clampf(remaining_ms / fade_ms, 0.0, 1.0)


func _add_nova(flash: FrostLanceGround.Flash) -> void:
	var nova := Nova.new()
	nova.position = flash.position
	nova.radius_px = flash.radius_px
	_novas.append(nova)
	var speed := flash.radius_px / (_look.core_flash_ms / 1000.0) * 1.6
	for index in _look.core_flake_count:
		var angle := TAU * index / maxi(1, _look.core_flake_count) + _rng.randf_range(-0.15, 0.15)
		_particles.emit(
			flash.position,
			Vector2.from_angle(angle) * speed * _rng.randf_range(0.7, 1.0),
			_look.core_flash_ms * _rng.randf_range(0.7, 1.1),
			_look.core_flake_color,
			2.0
		)


func _age_novas(delta_ms: float) -> void:
	var running: Array[Nova] = []
	for nova in _novas:
		nova.age_ms += delta_ms
		if nova.age_ms < _look.core_flash_ms:
			running.append(nova)
	_novas = running


func _sync_trails(flights: Array[FireballFlight], delta_ms: float) -> void:
	var kept: Array[RimeTrail] = []
	for trail in _trails:
		if flights.has(trail.flight):
			trail.to = trail.flight.position
			kept.append(trail)
			continue
		if trail.is_flying:
			trail.is_flying = false
			trail.fade_left_ms = _look.rime_fade_ms
		else:
			trail.fade_left_ms -= delta_ms
		if trail.fade_left_ms > 0.0:
			kept.append(trail)
	_trails = kept
	for flight in flights:
		var mark := flight.lance
		if mark == null or not mark.is_frost or mark.talents.frost_path_px <= 0.0:
			continue
		if _has_trail(flight):
			continue
		var trail := RimeTrail.new()
		trail.flight = flight
		trail.from = flight.position
		trail.to = flight.position
		_trails.append(trail)
	while _trails.size() > _look.max_rime_trails:
		_trails.pop_front()


func _has_trail(flight: FireballFlight) -> bool:
	for trail in _trails:
		if trail.flight == flight:
			return true
	return false


## Eine Wand oder ein Ring zerspringt: Eisbrocken fliegen von ihr weg.
func _break(wall: FrostLanceGround.IceWall) -> void:
	var talents := wall.mark.talents
	for index in _look.break_shard_count:
		var share := (index + 0.5) / maxi(1, _look.break_shard_count)
		var at := wall.center
		var away := Vector2.from_angle(TAU * share)
		if talents.ring_radius_px <= 0.0:
			var along := wall.direction.orthogonal().normalized()
			at += along * (share - 0.5) * talents.wall_length_px
			away = wall.direction.rotated(_rng.randf_range(-1.2, 1.2))
			away *= 1.0 if index % 2 == 0 else -1.0
		else:
			at += away * talents.ring_radius_px
		_particles.emit(
			at,
			away * _look.break_shard_speed_px_per_s * _rng.randf_range(0.5, 1.0),
			_look.break_life_ms * _rng.randf_range(0.6, 1.0),
			_look.shard_color,
			3.0
		)


func _build_wall(wall: FrostLanceGround.IceWall) -> Polygon2D:
	var talents := wall.mark.talents
	var node := _ice_polygon()
	node.position = wall.center
	if talents.ring_radius_px > 0.0:
		_shape_ring(node, talents.ring_radius_px)
		return node
	node.rotation = wall.direction.orthogonal().angle()
	var half_length := talents.wall_length_px / 2.0
	var half_width := talents.wall_width_px / 2.0
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for index in WALL_SEGMENTS + 1:
		var share := float(index) / WALL_SEGMENTS
		var x := -half_length + share * half_length * 2.0
		var taper := sin(share * PI) * 0.5 + 0.5
		var spike := _look.wall_spike_px * (0.5 + 0.5 * sin(index * 2.7 + wall.center.x))
		var jag := spike if index % 2 == 1 else 0.0
		top.append(Vector2(x, -(half_width + jag) * taper))
		bottom.append(Vector2(x, (half_width * 0.8 + jag * 0.4) * taper))
	bottom.reverse()
	var points := top + bottom
	var uvs := PackedVector2Array()
	for point in points:
		uvs.append(
			Vector2(
				(point.x + half_length) / (half_length * 2.0),
				(point.y + half_width) / (half_width * 2.0)
			)
		)
	node.polygon = points
	_set_uv(node, uvs)
	return node


## Ein Eisring aus Zacken, die schräg nach außen stehen (ein Vieleck je Zacke).
func _shape_ring(node: Polygon2D, radius: float) -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var polygons: Array = []
	var count := _look.ring_spike_count
	var length := _look.ring_spike_length_px
	var half_width := _look.ring_spike_width_px / 2.0
	for index in count:
		var angle := TAU * index / count + 0.08 * sin(index * 1.9)
		var out := Vector2.from_angle(angle)
		var side := out.orthogonal()
		var reach := length * (0.75 + 0.25 * sin(index * 2.3))
		var first := points.size()
		(
			points
			. append_array(
				[
					out * (radius - length * 0.25),
					out * radius - side * half_width,
					out * (radius + reach),
					out * radius + side * half_width,
				]
			)
		)
		uvs.append_array(
			[Vector2(0.0, 0.5), Vector2(0.3, 0.0), Vector2(1.0, 0.5), Vector2(0.3, 1.0)]
		)
		polygons.append(PackedInt32Array([first, first + 1, first + 2, first + 3]))
	node.polygon = points
	_set_uv(node, uvs)
	node.polygons = polygons


func _build_crystal(crystal: FrostLanceGround.Crystal) -> Polygon2D:
	var node := _ice_polygon()
	node.position = crystal.position
	var size := _look.seed_size_px
	node.polygon = PackedVector2Array(
		[
			Vector2(0, -size),
			Vector2(size * 0.55, 0),
			Vector2(0, size * 0.7),
			Vector2(-size * 0.55, 0)
		]
	)
	_set_uv(
		node,
		PackedVector2Array([Vector2(0, 0.5), Vector2(0.5, 0), Vector2(1, 0.5), Vector2(0.5, 1)])
	)
	return node


## UV von 0 bis 1 auf die weiße Textur (`StartSpellFx.white_texture`).
func _set_uv(node: Polygon2D, uvs: PackedVector2Array) -> void:
	var scaled := PackedVector2Array()
	for uv in uvs:
		scaled.append(uv * StartSpellFx.WHITE_TEXTURE_SIZE_PX)
	node.uv = scaled


func _ice_polygon() -> Polygon2D:
	var node := Polygon2D.new()
	node.antialiased = true
	node.texture = StartSpellFx.white_texture()
	var shader_material := ShaderMaterial.new()
	shader_material.shader = ICE_SHADER
	node.material = shader_material
	node.set_instance_shader_parameter(&"edge_color", _look.wall_edge_color)
	node.set_instance_shader_parameter(&"core_color", _look.wall_core_color)
	node.set_instance_shader_parameter(&"glint_color", _look.wall_glint_color)
	node.set_instance_shader_parameter(&"glint_per_s", _look.wall_glint_per_s)
	return node


func _draw() -> void:
	var flash := _get_flash_factor()
	for trail in _trails:
		_draw_trail(trail)
	for wall: FrostLanceGround.IceWall in _walls:
		_draw_wall_glow(wall, flash)
	for crystal: FrostLanceGround.Crystal in _crystals:
		var glow := _look.seed_glow_color
		glow.a *= flash * _fade_of(crystal.remaining_ms, _look.wall_fade_ms)
		StartSpellFx.draw_glow(self, crystal.position, _look.seed_size_px * 2.6, glow)
	for nova in _novas:
		_draw_nova(nova, flash)
	_particles.draw(self)


func _draw_wall_glow(wall: FrostLanceGround.IceWall, flash: float) -> void:
	var talents := wall.mark.talents
	var glow := _look.wall_glow_color
	glow.a *= flash * _fade_of(wall.remaining_ms, _look.wall_fade_ms)
	if talents.ring_radius_px > 0.0:
		var floor_color := _look.ring_floor_color
		floor_color.a *= _fade_of(wall.remaining_ms, _look.wall_fade_ms)
		draw_circle(wall.center, talents.ring_radius_px, floor_color, true, -1.0, true)
		draw_arc(wall.center, talents.ring_radius_px, 0.0, TAU, 64, glow, 6.0, true)
		return
	var along := wall.direction.orthogonal().normalized() * talents.wall_length_px / 3.0
	for step: float in [-1.0, 0.0, 1.0]:
		StartSpellFx.draw_glow(self, wall.center + along * step, talents.wall_length_px / 2.5, glow)


func _draw_nova(nova: Nova, flash: float) -> void:
	var t := nova.age_ms / _look.core_flash_ms
	var eased := 1.0 - (1.0 - t) * (1.0 - t)
	var radius := maxf(1.0, nova.radius_px * eased)
	var fill := _look.core_fill_color
	fill.a *= (1.0 - t) * flash
	StartSpellFx.draw_glow(self, nova.position, radius, fill)
	var ring := _look.core_ring_color
	ring.a *= 1.0 - t
	draw_arc(
		nova.position, radius, 0.0, TAU, 48, ring, _look.core_ring_width_px * (1.0 - 0.5 * t), true
	)


func _draw_trail(trail: RimeTrail) -> void:
	var fade := 1.0 if trail.is_flying else trail.fade_left_ms / _look.rime_fade_ms
	var band := _look.rime_color
	band.a *= fade
	draw_line(trail.from, trail.to, band, _look.rime_width_px, true)
	var path := trail.to - trail.from
	var length := path.length()
	if length <= 0.0:
		return
	var direction := path / length
	var side := direction.orthogonal()
	var marks := PackedVector2Array()
	var count := mini(int(length / _look.rime_crystal_spacing_px), 64)
	for index in count:
		var at := trail.from + direction * (index + 0.5) * _look.rime_crystal_spacing_px
		at += side * sin(index * 2.1) * _look.rime_width_px * 0.35
		var tilt := direction.rotated(0.9 * sin(index * 1.3)) * _look.rime_crystal_length_px / 2.0
		marks.append_array([at - tilt, at + tilt])
	var crystal_color := _look.rime_crystal_color
	crystal_color.a *= fade
	if not marks.is_empty():
		draw_multiline(marks, crystal_color, 1.5)


func _get_flash_factor() -> float:
	var content := GameState.game_content
	return ElementFireballLooks.get_flash_factor(
		content.element_config if content != null else null
	)
