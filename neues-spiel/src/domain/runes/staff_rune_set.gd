class_name StaffRuneSet
extends RefCounted
## Die Runen eines Stabs (PRD Stäbe/Runen/Passivbaum 6): die Fertigkeits-Rune und die
## Unterstützungs-Runen je Platz. Nach `create` nie verändert; jede Änderung gibt ein neues Objekt
## zurück.

## Kennung der Fertigkeits-Rune; leer = der Platz ist frei.
var skill_rune_id: StringName = &""
## Die Unterstützungs-Runen je Platz (Platz ab 0 -> Rune). Ein freier Platz hat keinen Eintrag.
var supports: Dictionary[int, SocketedRune] = {}


static func create(
	skill_id: StringName = &"", support_runes: Dictionary[int, SocketedRune] = {}
) -> StaffRuneSet:
	var rune_set := StaffRuneSet.new()
	rune_set.skill_rune_id = skill_id
	rune_set.supports = support_runes.duplicate()
	return rune_set


func is_empty() -> bool:
	return String(skill_rune_id).is_empty() and supports.is_empty()


## Die Rune in diesem Platz, oder `null`.
func get_support(slot_index: int) -> SocketedRune:
	return supports.get(slot_index)


## Wie oft diese Unterstützungs-Rune steckt (egal auf welcher Stufe).
func count_support_rune(rune_id: StringName) -> int:
	var copies := 0
	for slot_index in supports:
		if supports[slot_index].rune_id == rune_id:
			copies += 1
	return copies


## Die belegten Plätze in aufsteigender Reihenfolge (die Reihenfolge, in der die Runen wirken).
func get_occupied_slots() -> Array[int]:
	var slots: Array[int] = supports.keys()
	slots.sort()
	return slots


func with_skill(skill_id: StringName) -> StaffRuneSet:
	return create(skill_id, supports)


func with_support(slot_index: int, rune: SocketedRune) -> StaffRuneSet:
	var support_runes: Dictionary[int, SocketedRune] = supports.duplicate()
	support_runes[slot_index] = rune
	return create(skill_rune_id, support_runes)


func without_support(slot_index: int) -> StaffRuneSet:
	var support_runes: Dictionary[int, SocketedRune] = supports.duplicate()
	support_runes.erase(slot_index)
	return create(skill_rune_id, support_runes)


func to_dict() -> Dictionary:
	var support_list: Array = []
	for slot_index in get_occupied_slots():
		var rune := supports[slot_index]
		(
			support_list
			. append(
				{
					"slot": slot_index,
					"rune": String(rune.rune_id),
					"level": rune.level,
					"instance_id": rune.instance_id,
				}
			)
		)
	return {"skill": String(skill_rune_id), "supports": support_list}


## Das Gegenstück zu `to_dict`; `null`, wenn die Form nicht passt (Zahlen aus JSON sind `float`;
## `instance_id` gibt es seit Schema 28, leer bei einer gewöhnlichen Rune).
static func from_dict(raw: Variant) -> StaffRuneSet:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document: Dictionary = raw
	if (
		typeof(document.get("skill")) != TYPE_STRING
		or typeof(document.get("supports")) != TYPE_ARRAY
	):
		return null
	var support_runes: Dictionary[int, SocketedRune] = {}
	for raw_support: Variant in document["supports"]:
		if typeof(raw_support) != TYPE_DICTIONARY:
			return null
		var support: Dictionary = raw_support
		var slot_index: Variant = support.get("slot")
		var level: Variant = support.get("level")
		var rune_id: Variant = support.get("rune")
		var instance_id: Variant = support.get("instance_id")
		if not _is_whole(slot_index) or not _is_whole(level) or typeof(rune_id) != TYPE_STRING:
			return null
		if typeof(instance_id) != TYPE_STRING:
			return null
		if int(slot_index) < 0 or int(level) < 1 or (rune_id as String).is_empty():
			return null
		if support_runes.has(int(slot_index)):
			return null
		support_runes[int(slot_index)] = SocketedRune.create(
			StringName(rune_id), int(level), instance_id
		)
	return create(StringName(document["skill"]), support_runes)


static func _is_whole(raw: Variant) -> bool:
	if typeof(raw) == TYPE_INT:
		return true
	return typeof(raw) == TYPE_FLOAT and is_finite(raw) and raw == floorf(raw)
