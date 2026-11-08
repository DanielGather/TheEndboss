class_name MeltingPointStacks
extends RefCounted
## Die Stapel des Kunstwerk-Effekts Schmelzpunkt (PRD Crafting-Qualität 5.2): Jeder Treffer auf
## dasselbe Ziel erhöht den Schaden aller Fähigkeiten an diesem Ziel um `bonus_per_stack`, bis zu
## `max_stacks`; wird das Ziel `decay_after_s` Sekunden nicht getroffen, verfallen seine Stapel.
## Reine Entscheidung (Regel 5): Die Zeit kommt als `delta_ms` herein, der Zustand (Stapel je
## Ziel-ID) gehört zu einem Lauf. Ohne Effekt ist der Faktor immer 1.

var _effect: MeltingPointEffectDef = null
var _stacks: Dictionary[String, int] = {}
var _remaining_ms: Dictionary[String, float] = {}


static func create(effect: MeltingPointEffectDef) -> MeltingPointStacks:
	var stacks := MeltingPointStacks.new()
	stacks._effect = effect
	return stacks


## Wie viele Stapel hat dieses Ziel gerade?
func get_stacks(target_id: String) -> int:
	return _stacks.get(target_id, 0)


## Der Schadensfaktor auf dieses Ziel: 1 + Stapel mal Bonus je Stapel.
func get_factor(target_id: String) -> float:
	if _effect == null:
		return 1.0
	return 1.0 + get_stacks(target_id) * _effect.bonus_per_stack


## Ein Treffer auf dieses Ziel: ein Stapel mehr (höchstens `max_stacks`), der Verfall beginnt neu.
## Den Faktor dieses Treffers holt man vorher mit `get_factor`.
func register_hit(target_id: String) -> void:
	if _effect == null:
		return
	_stacks[target_id] = mini(get_stacks(target_id) + 1, _effect.max_stacks)
	_remaining_ms[target_id] = _effect.decay_after_s * 1000.0


## Lässt Zeit vergehen: Ziele, die zu lange nicht getroffen wurden, verlieren ihre Stapel.
func advance(delta_ms: float) -> void:
	for target_id: String in _remaining_ms.keys():
		_remaining_ms[target_id] -= delta_ms
		if _remaining_ms[target_id] <= 0.0:
			_remaining_ms.erase(target_id)
			_stacks.erase(target_id)
