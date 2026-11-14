class_name EmberLeap
extends RefCounted
## Glutsprung im Lauf (PRD Schmiede-Kunstwerke 3, Runde 2; Änderung mit Daniel vom 15.11.2026):
## Jeder Kill des Feuerballs startet an seiner Stelle eine Glutkugel. Sie fliegt mit `flight_speed`
## zum am weitesten entfernten Gegner in `hop_range`, den ihre Kette noch nicht getroffen hat, und
## trifft nur ihn (Gegner auf dem Weg bleiben unberührt). Von dort sucht sie das nächste Ziel, bis
## `hop_count` Treffer gemacht sind oder keiner mehr in Reichweite ist. Stirbt ihr Ziel im Flug,
## sucht sie von ihrer Stelle aus ein neues. Höchstens `max_chains` Kugeln fliegen zugleich. Reine
## Entscheidung (Regel 5), Zustand eines Laufs.


## Eine fliegende Glutkugel und ihre Kette.
class Ember:
	extends RefCounted
	var position: Vector2
	## Das Ziel, auf das sie gerade fliegt; leer = sie sucht im nächsten Bild eines.
	var target_id: String = ""
	var hops_left: int
	var hit_ids: Dictionary[String, bool] = {}


var _def: EmberLeapEffectDef
var _embers: Array[Ember] = []


static func create(def: EmberLeapEffectDef) -> EmberLeap:
	var leap := EmberLeap.new()
	leap._def = def
	return leap


## Ein Kill des Feuerballs bei `origin`: Eine Kugel startet (außer es fliegen schon genug).
func trigger(origin: Vector2) -> void:
	if _embers.size() >= _def.max_chains:
		return
	var ember := Ember.new()
	ember.position = origin
	ember.hops_left = _def.hop_count
	_embers.append(ember)


## Lässt die Kugeln fliegen und gibt die IDs der Gegner zurück, die sie in diesem Bild treffen.
func advance(delta_ms: float, targets: Array[TargetCandidate]) -> Array[String]:
	var hit_ids: Array[String] = []
	var flying: Array[Ember] = []
	var step := _def.flight_speed * delta_ms / 1000.0
	for ember in _embers:
		var target := _find_target(ember, targets)
		if target == null:
			continue
		ember.target_id = target.id
		ember.position = ember.position.move_toward(target.position, step)
		if ember.position.distance_to(target.position) > target.radius:
			flying.append(ember)
			continue
		hit_ids.append(target.id)
		ember.hit_ids[target.id] = true
		ember.target_id = ""
		ember.hops_left -= 1
		if ember.hops_left > 0:
			flying.append(ember)
	_embers = flying
	return hit_ids


## Wie viele Kugeln gerade fliegen.
func get_chain_count() -> int:
	return _embers.size()


## Wo die Kugeln gerade sind (für das Bild).
func get_ember_positions() -> PackedVector2Array:
	var positions := PackedVector2Array()
	for ember in _embers:
		positions.append(ember.position)
	return positions


## Das Ziel der Kugel: ihr bisheriges, solange es lebt, sonst der am weitesten entfernte Gegner in
## Reichweite, den die Kette noch nicht getroffen hat.
func _find_target(ember: Ember, targets: Array[TargetCandidate]) -> TargetCandidate:
	var farthest: TargetCandidate = null
	var farthest_distance := -1.0
	for target in targets:
		if target.id == ember.target_id:
			return target
		if ember.hit_ids.has(target.id):
			continue
		var distance := ember.position.distance_to(target.position)
		if distance > _def.hop_range or distance <= farthest_distance:
			continue
		farthest = target
		farthest_distance = distance
	# Kein Ziel oder es ist im Flug gestorben: das neue von der Stelle der Kugel aus.
	return farthest
