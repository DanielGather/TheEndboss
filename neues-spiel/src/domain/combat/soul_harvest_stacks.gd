class_name SoulHarvestStacks
extends RefCounted
## Die Stapel der Stabeigenschaft Seelenernte in einem Lauf oder Kampf: Jeder Stapel gibt mehr
## Schaden und läuft für sich ab; über die Obergrenze hinaus ersetzt ein neuer den ältesten. Ohne
## die Eigenschaft (`null`) gibt es nie Stapel. Zustand eines Laufs.

const MS_PER_SECOND: float = 1000.0

var _harvest: StaffTraitSoulHarvest = null
## Restzeit je Stapel in Millisekunden, der älteste zuerst.
var _remaining_ms: Array[float] = []


static func create(harvest_trait: StaffTraitSoulHarvest) -> SoulHarvestStacks:
	var stacks := SoulHarvestStacks.new()
	stacks._harvest = harvest_trait
	return stacks


## Die Eigenschaft des Stabs (`null` = keine; dann verfallen alle Stapel).
func set_trait(harvest_trait: StaffTraitSoulHarvest) -> void:
	_harvest = harvest_trait
	if _harvest == null:
		_remaining_ms.clear()


## So viele neue Stapel (ein Kill oder Treffer je Stapel).
func add(count: int = 1) -> void:
	if _harvest == null:
		return
	for _index in count:
		_remaining_ms.append(_harvest.duration_s * MS_PER_SECOND)
	while _remaining_ms.size() > _harvest.max_stacks:
		_remaining_ms.pop_front()


## Lässt die Zeit laufen; abgelaufene Stapel fallen weg.
func advance(delta_ms: float) -> void:
	var kept: Array[float] = []
	for remaining in _remaining_ms:
		if remaining - delta_ms > 0.0:
			kept.append(remaining - delta_ms)
	_remaining_ms = kept


func get_count() -> int:
	return _remaining_ms.size()


## Der Faktor auf den Schaden des nächsten Schusses (1 ohne Stapel).
func get_damage_factor() -> float:
	if _harvest == null:
		return 1.0
	return 1.0 + _harvest.damage_percent_per_stack * get_count() / 100.0
