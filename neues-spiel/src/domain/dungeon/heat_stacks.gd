class_name HeatStacks
extends RefCounted
## Aufheizen (Wandlung des Flammenmantels, PRD Fähigkeiten-Wandlung 4.3): Stapel je Gegner. Jeder
## Tick, der einen Gegner trifft, verstärkt den Treffer um seine Stapel und gibt ihm einen weiteren;
## wen ein Tick nicht trifft (er hat die Aura verlassen), verliert alle. Zustand eines Laufs.

var _stacks: Dictionary[String, int] = {}


## Verstärkt die Treffer eines Ticks (`bonus_percent` je Stapel) und zählt die Stapel weiter.
func heat(hits: Array[AbilityHit], bonus_percent: float, max_stacks: int) -> void:
	var next: Dictionary[String, int] = {}
	for hit in hits:
		var stacks: int = _stacks.get(hit.target_id, 0)
		hit.amount *= 1.0 + bonus_percent * stacks / 100.0
		next[hit.target_id] = mini(stacks + 1, max_stacks)
	_stacks = next


## Die Stapel dieses Gegners (0 ohne).
func get_stacks(target_id: String) -> int:
	return _stacks.get(target_id, 0)


## Alle Gegner mit Stapeln und ihre Stapel (eine Kopie).
func get_all() -> Dictionary[String, int]:
	return _stacks.duplicate()
