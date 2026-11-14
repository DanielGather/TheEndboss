class_name EmberLeap
extends RefCounted
## Glutsprung im Lauf (PRD Schmiede-Kunstwerke 3, Runde 2): Jeder Kill des Feuerballs startet eine
## Kette an seiner Stelle. Die Kette springt nach `hop_delay_ms` zum nächsten Gegner in
## `hop_range`, den sie noch nicht getroffen hat, und von dort weiter, bis `hop_count` Sprünge
## gemacht sind oder keiner mehr in Reichweite ist. Höchstens `max_chains` Ketten laufen zugleich.
## Reine Entscheidung (Regel 5), Zustand eines Laufs.


## Ein Sprung: von wo nach wo, auf welchen Gegner.
class Hop:
	extends RefCounted
	var from: Vector2
	var to: Vector2
	var target_id: String


class Chain:
	extends RefCounted
	var position: Vector2
	var hops_left: int
	var wait_ms: float
	var hit_ids: Dictionary[String, bool] = {}


var _def: EmberLeapEffectDef
var _chains: Array[Chain] = []


static func create(def: EmberLeapEffectDef) -> EmberLeap:
	var leap := EmberLeap.new()
	leap._def = def
	return leap


## Ein Kill des Feuerballs bei `origin`: Eine Kette startet (außer es laufen schon genug).
func trigger(origin: Vector2) -> void:
	if _chains.size() >= _def.max_chains:
		return
	var chain := Chain.new()
	chain.position = origin
	chain.hops_left = _def.hop_count
	chain.wait_ms = _def.hop_delay_ms
	_chains.append(chain)


## Lässt die Ketten laufen und gibt die Sprünge zurück, die jetzt fällig sind.
func advance(delta_ms: float, targets: Array[TargetCandidate]) -> Array[Hop]:
	var hops: Array[Hop] = []
	var running: Array[Chain] = []
	for chain in _chains:
		chain.wait_ms -= delta_ms
		if chain.wait_ms > 0.0:
			running.append(chain)
			continue
		var next := _find_nearest(chain, targets)
		if next == null:
			continue
		var hop := Hop.new()
		hop.from = chain.position
		hop.to = next.position
		hop.target_id = next.id
		hops.append(hop)
		chain.hit_ids[next.id] = true
		chain.position = next.position
		chain.hops_left -= 1
		chain.wait_ms = _def.hop_delay_ms
		if chain.hops_left > 0:
			running.append(chain)
	_chains = running
	return hops


func get_chain_count() -> int:
	return _chains.size()


func _find_nearest(chain: Chain, targets: Array[TargetCandidate]) -> TargetCandidate:
	var nearest: TargetCandidate = null
	var nearest_distance := _def.hop_range
	for target in targets:
		if chain.hit_ids.has(target.id):
			continue
		var distance := chain.position.distance_to(target.position)
		# Der Gegner, der eben gestorben ist, steht genau an der Stelle der Kette.
		if distance <= 0.001 or distance > nearest_distance:
			continue
		nearest = target
		nearest_distance = distance
	return nearest
