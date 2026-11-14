class_name RetaliationRing
extends RefCounted
## Rachefeuer im Lauf (PRD Schmiede-Kunstwerke 3; Änderung mit Daniel, 14.11.2026): Fällt das Leben
## der Figur unter eine Schwelle der Config, breitet sich an ihrer Stelle ein Ring bis
## `max_radius` aus; jeder Gegner, den der Ring erreicht, ist einmal getroffen. Jede Schwelle löst
## einmal je Lauf aus, auch wenn die Figur darüber heilt und wieder fällt. Reine Entscheidung
## (Regel 5), Zustand eines Laufs.

## Kein Ring unterwegs.
const INACTIVE: float = -1.0

var _def: RetaliationRingEffectDef
var _used_thresholds: Array[bool] = []
var _elapsed_ms: float = INACTIVE
var _center: Vector2 = Vector2.ZERO
var _hit_ids: Dictionary[String, bool] = {}


static func create(def: RetaliationRingEffectDef) -> RetaliationRing:
	var ring := RetaliationRing.new()
	ring._def = def
	for _threshold in def.trigger_below_hp_fractions:
		ring._used_thresholds.append(false)
	return ring


## Die Figur hat Schaden genommen und steht jetzt bei `hp_fraction` ihres Lebens: Ist sie unter
## eine noch nicht verbrauchte Schwelle gefallen, startet bei `center` ein Ring (fällt sie unter
## mehrere zugleich, verbraucht ein Ring alle). Gibt zurück, ob ein Ring gestartet ist.
func trigger(center: Vector2, hp_fraction: float) -> bool:
	var has_crossed := false
	for threshold_index in _def.trigger_below_hp_fractions.size():
		var threshold := _def.trigger_below_hp_fractions[threshold_index]
		if not _used_thresholds[threshold_index] and hp_fraction < threshold:
			_used_thresholds[threshold_index] = true
			has_crossed = true
	if not has_crossed:
		return false
	_elapsed_ms = 0.0
	_center = center
	_hit_ids.clear()
	return true


## Lässt den Ring wachsen und gibt die IDs der Gegner zurück, die er jetzt neu erreicht.
func advance(delta_ms: float, targets: Array[TargetCandidate]) -> Array[String]:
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


## Wie weit der Ring ist (0 bis 1; 0, solange keiner unterwegs ist).
func get_progress() -> float:
	if not is_active():
		return 0.0
	return clampf(_elapsed_ms / _def.expand_ms, 0.0, 1.0)


## Der Radius des Rings gerade (0, solange keiner unterwegs ist).
func get_radius() -> float:
	return _def.max_radius * get_progress()


func get_center() -> Vector2:
	return _center
