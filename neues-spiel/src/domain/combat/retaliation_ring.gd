class_name RetaliationRing
extends RefCounted
## Rachefeuer im Lauf (PRD Schmiede-Kunstwerke 3): Nach einem Treffer gegen die Figur breitet sich
## an ihrer Stelle ein Ring bis `max_radius` aus; jeder Gegner, den der Ring erreicht, ist einmal
## getroffen. Danach wartet der Effekt `cooldown_s`. Reine Entscheidung (Regel 5), Zustand eines
## Laufs.

## Kein Ring unterwegs.
const INACTIVE: float = -1.0

var _def: RetaliationRingEffectDef
var _cooldown_ms: float = 0.0
var _elapsed_ms: float = INACTIVE
var _center: Vector2 = Vector2.ZERO
var _hit_ids: Dictionary[String, bool] = {}


static func create(def: RetaliationRingEffectDef) -> RetaliationRing:
	var ring := RetaliationRing.new()
	ring._def = def
	return ring


## Die Figur hat bei `center` Schaden genommen: Ein Ring startet, wenn die Wartezeit um ist. Gibt
## zurück, ob er gestartet ist.
func trigger(center: Vector2) -> bool:
	if _cooldown_ms > 0.0:
		return false
	_cooldown_ms = _def.cooldown_s * 1000.0
	_elapsed_ms = 0.0
	_center = center
	_hit_ids.clear()
	return true


## Lässt den Ring wachsen und gibt die IDs der Gegner zurück, die er jetzt neu erreicht.
func advance(delta_ms: float, targets: Array[TargetCandidate]) -> Array[String]:
	_cooldown_ms = maxf(0.0, _cooldown_ms - delta_ms)
	var hit_ids: Array[String] = []
	if not is_active():
		return hit_ids
	_elapsed_ms += delta_ms
	var radius := get_radius()
	for target in targets:
		if _hit_ids.has(target.id):
			continue
		if _center.distance_to(target.position) - target.radius <= radius:
			_hit_ids[target.id] = true
			hit_ids.append(target.id)
	if _elapsed_ms >= _def.expand_ms:
		_elapsed_ms = INACTIVE
	return hit_ids


func is_active() -> bool:
	return _elapsed_ms != INACTIVE


## Der Radius des Rings gerade (0, solange keiner unterwegs ist).
func get_radius() -> float:
	if not is_active():
		return 0.0
	return _def.max_radius * clampf(_elapsed_ms / _def.expand_ms, 0.0, 1.0)


func get_center() -> Vector2:
	return _center
