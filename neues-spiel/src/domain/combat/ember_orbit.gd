class_name EmberOrbit
extends RefCounted
## Glutorbit im Lauf (PRD Schmiede-Kunstwerke 3): Die Steine kreisen gleichmäßig verteilt um die
## Figur. Berührt ein Stein einen Gegner (Kreis gegen Kreis), ist er getroffen; derselbe Gegner
## höchstens einmal je `hit_cooldown_ms`. Reine Entscheidung (Regel 5), Zustand eines Laufs.

var _def: EmberOrbitEffectDef
var _angle_rad: float = 0.0
var _cooldown_ms_by_target: Dictionary[String, float] = {}


static func create(def: EmberOrbitEffectDef) -> EmberOrbit:
	var orbit := EmberOrbit.new()
	orbit._def = def
	return orbit


## Dreht die Steine weiter und gibt die IDs der Gegner zurück, die jetzt getroffen sind.
func advance(delta_ms: float, center: Vector2, targets: Array[TargetCandidate]) -> Array[String]:
	_angle_rad = fmod(_angle_rad + TAU * delta_ms / 1000.0 / _def.revolution_s, TAU)
	for target_id: String in _cooldown_ms_by_target.keys():
		_cooldown_ms_by_target[target_id] -= delta_ms
		if _cooldown_ms_by_target[target_id] <= 0.0:
			_cooldown_ms_by_target.erase(target_id)
	var stones := get_stone_positions(center)
	var hit_ids: Array[String] = []
	for target in targets:
		if _cooldown_ms_by_target.has(target.id):
			continue
		for stone in stones:
			if stone.distance_to(target.position) <= _def.stone_radius + target.radius:
				hit_ids.append(target.id)
				_cooldown_ms_by_target[target.id] = _def.hit_cooldown_ms
				break
	return hit_ids


## Wo die Steine gerade stehen (gleichmäßig auf dem Kreis um `center`).
func get_stone_positions(center: Vector2) -> PackedVector2Array:
	var positions := PackedVector2Array()
	for stone_index in _def.stone_count:
		var angle := _angle_rad + TAU * stone_index / _def.stone_count
		positions.append(center + Vector2(cos(angle), sin(angle)) * _def.orbit_radius)
	return positions
