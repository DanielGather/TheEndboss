class_name PhaseEmber
extends RefCounted
## Phasenglut im Kampf (PRD Schmiede-Kunstwerke 3, Runde 3; brennender Boden mit Daniel vom
## 15.11.2026): Jeder Blink legt eine Spur von Start bis Ziel, und um das Ziel brennt der Boden
## (`ground_radius`). Beide brennen `trail_duration_ms` lang und treffen alle `trail_tick_ms` jeden
## Gegner, dessen Kreis an die Linie (`trail_radius`) oder in den Boden reicht, je Takt einmal. Am
## Ziel explodiert der Blink einmal (Radius `explosion_radius`). Mehrere Spuren brennen
## nebeneinander. Reine Entscheidung (Regel 5), Zustand eines Kampfs.


## Eine brennende Spur mit dem brennenden Boden um ihr Ende.
class Trail:
	extends RefCounted
	var start: Vector2
	var end: Vector2
	var age_ms: float = 0.0
	var ticks_done: int = 0


var _def: PhaseEmberEffectDef
var _trails: Array[Trail] = []
var _pending_explosions: PackedVector2Array = PackedVector2Array()


static func create(def: PhaseEmberEffectDef) -> PhaseEmber:
	var phase := PhaseEmber.new()
	phase._def = def
	return phase


## Die Figur ist von `start` nach `end` geblinkt: Eine Spur beginnt, am Ziel wartet eine Explosion.
func on_blink(start: Vector2, end: Vector2) -> void:
	var trail := Trail.new()
	trail.start = start
	trail.end = end
	_trails.append(trail)
	_pending_explosions.append(end)


## Die Explosionen seit dem letzten Aufruf: die IDs der Gegner in ihrem Radius (jede Explosion
## einmal).
func take_explosion_hits(targets: Array[TargetCandidate]) -> Array[String]:
	var hit_ids: Array[String] = []
	for center in _pending_explosions:
		for target in targets:
			if center.distance_to(target.position) - target.radius <= _def.explosion_radius:
				hit_ids.append(target.id)
	_pending_explosions.clear()
	return hit_ids


## Die Spuren altern; je fälligem Takt die IDs der Gegner auf Spur oder Boden (ein Gegner auf zwei
## Spuren zweimal). Ausgebrannte Spuren verschwinden.
func advance(delta_ms: float, targets: Array[TargetCandidate]) -> Array[String]:
	var hit_ids: Array[String] = []
	var tick_count := floori(_def.trail_duration_ms / _def.trail_tick_ms)
	var burning: Array[Trail] = []
	for trail in _trails:
		trail.age_ms += delta_ms
		while (
			trail.ticks_done < tick_count
			and trail.age_ms >= (trail.ticks_done + 1) * _def.trail_tick_ms
		):
			trail.ticks_done += 1
			hit_ids.append_array(_find_on_trail(trail, targets))
		if trail.age_ms < _def.trail_duration_ms:
			burning.append(trail)
	_trails = burning
	return hit_ids


## Die Spuren, die gerade brennen (für das Bild).
func get_trails() -> Array[Trail]:
	return _trails


## Wie weit eine Spur ausgebrannt ist (0 neu, 1 erloschen).
func get_burn_progress(trail: Trail) -> float:
	return clampf(trail.age_ms / _def.trail_duration_ms, 0.0, 1.0)


func _find_on_trail(trail: Trail, targets: Array[TargetCandidate]) -> Array[String]:
	var hit_ids: Array[String] = []
	for target in targets:
		var closest := _closest_point_on_segment(target.position, trail.start, trail.end)
		var is_on_line := closest.distance_to(target.position) - target.radius <= _def.trail_radius
		var is_on_ground := (
			trail.end.distance_to(target.position) - target.radius <= _def.ground_radius
		)
		if is_on_line or is_on_ground:
			hit_ids.append(target.id)
	return hit_ids


static func _closest_point_on_segment(point: Vector2, start: Vector2, end: Vector2) -> Vector2:
	var segment := end - start
	var length_squared := segment.length_squared()
	if length_squared == 0.0:
		return start
	var along := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return start + segment * along
