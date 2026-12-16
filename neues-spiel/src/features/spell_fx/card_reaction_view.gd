class_name CardReactionView
extends Node2D
## Das Bild der Reaktionen Splittertod und Thermoschock (PRD Karten, Builds und Entwicklungen 8.1
## und 8.2), im Dungeon über den Gegnern (`DungeonEnemies.show_card_reactions`).
## - Splittertod (`show_shatter_death`): Der Eisblock des Toten birst mit kaltem Blitz und losen
##   Eiszacken; je Ziel fliegt eine Eisscherbe mit Reifspur zum Getroffenen und zerstiebt dort in
##   Reif-Funken.
## - Thermoschock (`show_thermal_shock`): Die Mitte blitzt weißglühend auf, eine Feuerwalze läuft
##   bis an den Rand der Fläche, Eisbrocken fliegen glühend davon, Dampf steigt auf, Glutfunken
##   stieben.
## Beides kurz, mit Licht aus einem kleinen Vorrat; „Blitzen verringern“ dämpft Licht und
## Aufblitzen. Werte aus dem `CardReactionLook`. Nur Anzeige: Wen die Reaktion trifft, steht schon
## fest.

## Ecken der Feuerwalze (reine Zeichen-Auflösung).
const RING_POINT_COUNT: int = 48

var _look: CardReactionLook = null
var _shatter_deaths: Array[ShatterDeath] = []
var _thermal_shocks: Array[ThermalShock] = []
var _lights: Array[PointLight2D] = []
var _light_ages_ms: PackedFloat32Array = PackedFloat32Array()
var _sparks: FxSparks = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Ein Splittertod: Mitte, Ziele der Scherben und welche schon angekommen sind.
class ShatterDeath:
	extends RefCounted
	var center: Vector2
	var targets: PackedVector2Array
	var arrived: bool = false
	var age_ms: float = 0.0
	## Drehung der losen Zacken, damit nicht jeder Splittertod gleich aussieht.
	var turn: float = 0.0


## Ein Thermoschock um den zerschmetterten Gegner.
class ThermalShock:
	extends RefCounted
	var center: Vector2
	var radius: float
	var age_ms: float = 0.0
	var turn: float = 0.0


static func create(look: CardReactionLook) -> CardReactionView:
	var view := CardReactionView.new()
	view.name = "CardReactionView"
	view._look = look
	view._rng.randomize()
	view.material = FireballEffectView.additive_material()
	view._sparks = FxSparks.create(look.max_sparks)
	view._sparks.drag_per_s = 2.5
	for _index in look.max_lights:
		var light := StartSpellFx.build_light(look.light_radius_px, look.frost_light_color)
		view.add_child(light)
		view._lights.append(light)
		view._light_ages_ms.append(-1.0)
	return view


## Zeigt jede Reaktion aus `bursts` (`CardElementEffects.take_bursts`).
func show_bursts(bursts: Array[CardReactionBurst]) -> void:
	for burst in bursts:
		match burst.kind:
			CardReactionBurst.Kind.SHATTER_DEATH:
				show_shatter_death(burst.center, burst.target_positions)
			CardReactionBurst.Kind.THERMAL_SHOCK:
				show_thermal_shock(burst.center, burst.radius_px)


## Splittertod bei `center`: der Block birst, je Punkt in `targets` fliegt eine Scherbe dorthin.
func show_shatter_death(center: Vector2, targets: PackedVector2Array) -> void:
	if _shatter_deaths.size() >= _look.max_shatter_deaths:
		_shatter_deaths.pop_front()
	var death := ShatterDeath.new()
	death.center = center
	death.targets = targets
	death.turn = _rng.randf() * TAU
	_shatter_deaths.append(death)
	_light_up(center, _look.frost_light_color)
	_burst_sparks(center, _look.hit_spark_count, _look.frost_spark_color, 1.0)
	queue_redraw()


## Thermoschock bei `center` mit der Fläche bis `radius`.
func show_thermal_shock(center: Vector2, radius: float) -> void:
	if _thermal_shocks.size() >= _look.max_thermal_shocks:
		_thermal_shocks.pop_front()
	var shock := ThermalShock.new()
	shock.center = center
	shock.radius = radius
	shock.turn = _rng.randf() * TAU
	_thermal_shocks.append(shock)
	_light_up(center, _look.fire_light_color)
	_burst_sparks(center, _look.ember_spark_count, _look.ember_spark_color, 1.6)
	queue_redraw()


func get_shatter_death_count() -> int:
	return _shatter_deaths.size()


## Wo die Scherbe `shard` des Splittertods `index` gerade fliegt.
func get_shard_position(index: int, shard: int) -> Vector2:
	var death := _shatter_deaths[index]
	return _shard_position(death, death.targets[shard], _flight_share(death))


func get_thermal_shock_count() -> int:
	return _thermal_shocks.size()


## Radius der Feuerwalze des Thermoschocks `index`.
func get_blast_ring_radius(index: int) -> float:
	return _ring_radius(_thermal_shocks[index])


func get_lit_lights() -> Array[PointLight2D]:
	var lit: Array[PointLight2D] = []
	for light in _lights:
		if light.enabled:
			lit.append(light)
	return lit


func get_spark_count() -> int:
	return _sparks.get_count()


func advance(delta_s: float) -> void:
	var delta_ms := delta_s * 1000.0
	_sparks.advance(delta_ms)
	var shattering: Array[ShatterDeath] = []
	for death in _shatter_deaths:
		death.age_ms += delta_ms
		if not death.arrived and death.age_ms >= _look.shard_flight_ms:
			death.arrived = true
			for target in death.targets:
				_burst_sparks(target, _look.hit_spark_count, _look.frost_spark_color, 1.0)
		if death.age_ms < _shatter_life_ms():
			shattering.append(death)
	_shatter_deaths = shattering
	var blasting: Array[ThermalShock] = []
	for shock in _thermal_shocks:
		shock.age_ms += delta_ms
		if shock.age_ms < _look.blast_ms:
			blasting.append(shock)
	_thermal_shocks = blasting
	_advance_lights(delta_ms)
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func _shatter_life_ms() -> float:
	return maxf(_look.burst_ms, _look.shard_flight_ms)


func _flight_share(death: ShatterDeath) -> float:
	return clampf(death.age_ms / _look.shard_flight_ms, 0.0, 1.0)


## Die Scherbe startet schnell und bremst kurz vor dem Ziel.
func _shard_position(death: ShatterDeath, target: Vector2, share: float) -> Vector2:
	var eased := 1.0 - pow(1.0 - clampf(share, 0.0, 1.0), 2.0)
	return death.center.lerp(target, eased)


func _ring_radius(shock: ThermalShock) -> float:
	var share := clampf(shock.age_ms / _look.blast_ring_ms, 0.0, 1.0)
	return shock.radius * (1.0 - pow(1.0 - share, 3.0))


func _draw() -> void:
	var flash := _get_flash_factor()
	for shock in _thermal_shocks:
		_draw_thermal_shock(shock, flash)
	for death in _shatter_deaths:
		_draw_shatter_death(death, flash)
	_sparks.draw(self)


func _draw_shatter_death(death: ShatterDeath, flash: float) -> void:
	var burst_share := clampf(death.age_ms / _look.burst_ms, 0.0, 1.0)
	var fade := 1.0 - burst_share
	if fade > 0.0:
		var glow := _look.burst_color
		glow.a *= fade * fade * flash
		StartSpellFx.draw_glow(
			self, death.center, _look.burst_radius_px * (0.6 + burst_share), glow
		)
		var reach := _look.burst_spike_reach_px * (1.0 - pow(fade, 3.0))
		for index in _look.burst_spike_count:
			var angle := death.turn + TAU * index / _look.burst_spike_count + sin(index * 2.3) * 0.3
			var direction := Vector2.from_angle(angle)
			var head := death.center + direction * reach * (0.7 + 0.3 * absf(sin(index * 1.7)))
			_draw_shard(head, direction, _look.shard_length_px * 0.6 * fade, fade)
	if death.arrived:
		return
	var share := _flight_share(death)
	for target in death.targets:
		var head := _shard_position(death, target, share)
		var direction := (target - death.center).normalized()
		_draw_trail(death, target, share)
		_draw_shard(head, direction, _look.shard_length_px, 1.0)


## Die Reifspur: Glieder hinter der Scherbe, nach hinten dünner und blasser.
func _draw_trail(death: ShatterDeath, target: Vector2, share: float) -> void:
	const STEPS: int = 6
	var trail := _look.shard_trail_color
	for step in STEPS:
		var front := share - _look.shard_trail_share * float(step) / STEPS
		var back := share - _look.shard_trail_share * float(step + 1) / STEPS
		if front <= 0.0:
			break
		var thin := 1.0 - float(step) / STEPS
		draw_line(
			_shard_position(death, target, front),
			_shard_position(death, target, maxf(back, 0.0)),
			Color(trail, trail.a * thin),
			maxf(1.0, _look.shard_trail_width_px * thin),
			true
		)


## Eine Eisscherbe: schmale Raute mit der Spitze in Flugrichtung, heller Kern.
func _draw_shard(head: Vector2, direction: Vector2, length: float, alpha: float) -> void:
	if length <= 0.5 or alpha <= 0.0:
		return
	var side := (
		direction.orthogonal() * _look.shard_width_px * 0.5 * (length / _look.shard_length_px)
	)
	var tip := head + direction * length * 0.5
	var tail := head - direction * length * 0.5
	var outline := PackedVector2Array([tip, head + side, tail, head - side])
	draw_colored_polygon(outline, Color(_look.shard_color, _look.shard_color.a * alpha))
	var core := PackedVector2Array()
	for point in outline:
		core.append(head + (point - head) * 0.45)
	draw_colored_polygon(core, Color(_look.shard_core_color, _look.shard_core_color.a * alpha))


func _draw_thermal_shock(shock: ThermalShock, flash: float) -> void:
	var share := clampf(shock.age_ms / _look.blast_ms, 0.0, 1.0)
	var fade := 1.0 - share
	var radius := _ring_radius(shock)
	var fill := _look.blast_fill_color
	fill.a *= fade * (0.5 + 0.5 * flash)
	StartSpellFx.draw_glow(self, shock.center, radius * 1.15, fill)
	var hot := _look.blast_flash_color
	hot.a *= pow(fade, 3.0) * flash
	StartSpellFx.draw_glow(
		self, shock.center, shock.radius * _look.blast_flash_share * (0.5 + share), hot
	)
	var ring := _look.blast_ring_color
	ring.a *= fade
	draw_arc(
		shock.center,
		radius,
		0.0,
		TAU,
		RING_POINT_COUNT,
		ring,
		maxf(1.0, _look.blast_ring_width_px * fade),
		true
	)
	_draw_steam(shock, share)
	_draw_ice_chunks(shock, share)


## Eisbrocken: kleine kantige Vierecke, die nach außen fliegen, sich drehen und dabei aufglühen.
func _draw_ice_chunks(shock: ThermalShock, share: float) -> void:
	var fade := 1.0 - share
	var reach := shock.radius * _look.ice_chunk_reach_share * (1.0 - pow(fade, 3.0))
	var color := _look.ice_chunk_color.lerp(_look.blast_ring_color, minf(share * 1.5, 1.0))
	color.a *= fade
	for index in _look.ice_chunk_count:
		var angle := shock.turn + TAU * index / _look.ice_chunk_count + sin(index * 1.9) * 0.35
		var at := (
			shock.center + Vector2.from_angle(angle) * reach * (0.6 + 0.4 * absf(sin(index * 2.7)))
		)
		var size := _look.ice_chunk_size_px * (0.7 + 0.3 * absf(cos(index * 1.3))) * fade
		var spin := angle + share * (4.0 if index % 2 == 0 else -4.0)
		var chunk := PackedVector2Array()
		for corner in 4:
			var stretch := 1.0 if corner % 2 == 0 else 0.6
			chunk.append(at + Vector2.from_angle(spin + corner * PI / 2.0) * size * stretch)
		draw_colored_polygon(chunk, color)


## Dampf: weiche Wolken, die aus der Mitte aufsteigen, wachsen und vergehen.
func _draw_steam(shock: ThermalShock, share: float) -> void:
	var strength := sin(PI * share)
	for index in _look.steam_count:
		var spread := sin(shock.turn + index * 2.4) * shock.radius * 0.5
		var lag := 0.6 + 0.4 * absf(sin(index * 1.3))
		var at := shock.center + Vector2(spread, -_look.steam_rise_px * share * lag)
		var steam := _look.steam_color
		steam.a *= strength
		StartSpellFx.draw_glow(self, at, _look.steam_radius_px * (0.6 + 0.8 * share), steam)


func _burst_sparks(at: Vector2, count: int, color: Color, speed_factor: float) -> void:
	for _spark in count:
		var direction := Vector2.from_angle(_rng.randf() * TAU)
		var speed := _look.spark_speed_px_per_s * speed_factor * _rng.randf_range(0.4, 1.0)
		_sparks.emit(at, direction * speed, _look.spark_life_ms, color, _look.spark_width_px)


## Ein freies Licht aus dem Vorrat bei `at`; ist keins frei, das älteste.
func _light_up(at: Vector2, color: Color) -> void:
	var energy := _look.light_energy * _get_flash_factor()
	if _lights.is_empty() or energy <= 0.0:
		return
	var chosen := 0
	for index in _lights.size():
		if _light_ages_ms[index] < 0.0:
			chosen = index
			break
		if _light_ages_ms[index] > _light_ages_ms[chosen]:
			chosen = index
	var light := _lights[chosen]
	light.position = at
	light.color = color
	light.energy = energy
	light.enabled = true
	_light_ages_ms[chosen] = 0.0


func _advance_lights(delta_ms: float) -> void:
	var energy := _look.light_energy * _get_flash_factor()
	for index in _lights.size():
		if _light_ages_ms[index] < 0.0:
			continue
		_light_ages_ms[index] += delta_ms
		var light := _lights[index]
		if _light_ages_ms[index] >= _look.light_ms:
			_light_ages_ms[index] = -1.0
			light.enabled = false
			continue
		light.energy = energy * (1.0 - _light_ages_ms[index] / _look.light_ms)


func _get_flash_factor() -> float:
	var content := GameState.game_content
	return ElementFireballLooks.get_flash_factor(
		content.element_config if content != null else null
	)
