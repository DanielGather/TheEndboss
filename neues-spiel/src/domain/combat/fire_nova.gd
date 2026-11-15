class_name FireNova
extends RefCounted
## Feuernova im Lauf (PRD Schmiede-Kunstwerke 3, Runde 3): Der Lauf zählt die Kills; jeder
## `kills_per_nova`. startet an der Stelle der Figur eine Welle, die bis `max_radius` wächst. Jeder
## Gegner, den sie erreicht, ist einmal getroffen. Kills über die Schwelle hinaus zählen für die
## nächste Welle. Reine Entscheidung (Regel 5), Zustand eines Laufs.

## Keine Welle unterwegs.
const INACTIVE: float = -1.0

var _def: FireNovaEffectDef
var _kills: int = 0
var _elapsed_ms: float = INACTIVE
var _center: Vector2 = Vector2.ZERO
var _hit_ids: Dictionary[String, bool] = {}


static func create(def: FireNovaEffectDef) -> FireNova:
	var nova := FireNova.new()
	nova._def = def
	return nova


## `kill_count` Gegner sind gestorben, die Figur steht bei `player_position`. Erreicht der Zähler
## die Schwelle, startet dort eine Welle (auch bei mehreren Schwellen zugleich nur eine). Gibt
## zurück, ob eine gestartet ist.
func on_kills(kill_count: int, player_position: Vector2) -> bool:
	_kills += kill_count
	if _kills < _def.kills_per_nova:
		return false
	_kills %= _def.kills_per_nova
	_elapsed_ms = 0.0
	_center = player_position
	_hit_ids.clear()
	return true


## Lässt die Welle wachsen und gibt die IDs der Gegner zurück, die sie jetzt neu erreicht.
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


## Wie weit die Welle ist (0 bis 1; 0, solange keine unterwegs ist).
func get_progress() -> float:
	if not is_active():
		return 0.0
	return clampf(_elapsed_ms / _def.expand_ms, 0.0, 1.0)


## Der Radius der Welle gerade (0, solange keine unterwegs ist).
func get_radius() -> float:
	return _def.max_radius * get_progress()


func get_center() -> Vector2:
	return _center
