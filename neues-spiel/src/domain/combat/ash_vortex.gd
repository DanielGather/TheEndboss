class_name AshVortex
extends RefCounted
## Aschenwirbel im Lauf (PRD Schmiede-Kunstwerke 3, Runde 2): Ein Treffer des Feuerballs startet an
## seiner Stelle einen Wirbel (wenn die Wartezeit um ist). Solange er läuft, zieht er jeden Gegner
## im Radius mit `pull_speed` zur Mitte, ohne über sie hinauszuschießen. Reine Entscheidung (Regel
## 5), Zustand eines Laufs.

## Kein Wirbel unterwegs.
const INACTIVE: float = -1.0

var _def: AshVortexEffectDef
var _cooldown_ms: float = 0.0
var _elapsed_ms: float = INACTIVE
var _center: Vector2 = Vector2.ZERO


static func create(def: AshVortexEffectDef) -> AshVortex:
	var vortex := AshVortex.new()
	vortex._def = def
	return vortex


## Ein Treffer bei `center`: Ein Wirbel startet, wenn die Wartezeit um ist. Gibt zurück, ob er
## gestartet ist.
func trigger(center: Vector2) -> bool:
	if _cooldown_ms > 0.0:
		return false
	_cooldown_ms = _def.cooldown_s * 1000.0
	_elapsed_ms = 0.0
	_center = center
	return true


## Ein Bild: gibt je gezogenem Gegner (ID) die Verschiebung dieses Bildes zur Mitte zurück.
func advance(delta_ms: float, targets: Array[TargetCandidate]) -> Dictionary[String, Vector2]:
	_cooldown_ms = maxf(0.0, _cooldown_ms - delta_ms)
	var pulls: Dictionary[String, Vector2] = {}
	if not is_active():
		return pulls
	_elapsed_ms += delta_ms
	var step := _def.pull_speed * delta_ms / 1000.0
	for target in targets:
		var to_center := _center - target.position
		var distance := to_center.length()
		if distance > _def.radius or distance <= 0.001:
			continue
		pulls[target.id] = to_center / distance * minf(step, distance)
	if _elapsed_ms >= _def.duration_ms:
		_elapsed_ms = INACTIVE
	return pulls


func is_active() -> bool:
	return _elapsed_ms != INACTIVE


func get_center() -> Vector2:
	return _center


## Wie weit der Wirbel ist (0 bis 1; 0 ohne Wirbel).
func get_progress() -> float:
	if not is_active():
		return 0.0
	return clampf(_elapsed_ms / _def.duration_ms, 0.0, 1.0)
