class_name StaffRunes
extends RefCounted
## Die Runen aller Stäbe des Spielers (PRD Stäbe/Runen/Passivbaum 6, Schlüssel `staff_runes` im
## Spielstand): je Stab-Instanz ihr `StaffRuneSet`. Die Runen bleiben im Stab, wenn er ins Lager
## wandert. Nach `create` nie verändert; jede Änderung gibt ein neues Objekt zurück.

## Instanz-ID des Stabs -> seine Runen. Ein Stab ohne Runen hat keinen Eintrag.
var sets: Dictionary[String, StaffRuneSet] = {}


static func create(rune_sets: Dictionary[String, StaffRuneSet]) -> StaffRunes:
	var staff_runes := StaffRunes.new()
	for instance_id in rune_sets:
		if not rune_sets[instance_id].is_empty():
			staff_runes.sets[instance_id] = rune_sets[instance_id]
	return staff_runes


static func create_empty() -> StaffRunes:
	return StaffRunes.new()


## Die Runen dieses Stabs (leer, wenn er keine trägt).
func get_set(instance_id: String) -> StaffRuneSet:
	return sets.get(instance_id, StaffRuneSet.create())


## Trägt dieser Stab mindestens eine Rune?
func has_runes(instance_id: String) -> bool:
	return sets.has(instance_id)


## Wie viele Fertigkeits-Runen in Stäben stecken (auch im Bindungsplatz).
func count_skill_runes() -> int:
	var skill_runes := 0
	for instance_id in sets:
		if not String(sets[instance_id].skill_rune_id).is_empty():
			skill_runes += 1
		if not String(sets[instance_id].bound_skill_rune_id).is_empty():
			skill_runes += 1
	return skill_runes


func with_set(instance_id: String, rune_set: StaffRuneSet) -> StaffRunes:
	var rune_sets: Dictionary[String, StaffRuneSet] = sets.duplicate()
	rune_sets[instance_id] = rune_set
	return create(rune_sets)


func without_staff(instance_id: String) -> StaffRunes:
	var rune_sets: Dictionary[String, StaffRuneSet] = sets.duplicate()
	rune_sets.erase(instance_id)
	return create(rune_sets)


func to_dict() -> Dictionary:
	var document := {}
	for instance_id in sets:
		document[instance_id] = sets[instance_id].to_dict()
	return document


## Das Gegenstück zu `to_dict`; `null`, wenn die Form nicht passt.
static func from_dict(raw: Variant) -> StaffRunes:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var rune_sets: Dictionary[String, StaffRuneSet] = {}
	for instance_id: Variant in raw:
		if typeof(instance_id) != TYPE_STRING:
			return null
		var rune_set := StaffRuneSet.from_dict(raw[instance_id])
		if rune_set == null:
			return null
		rune_sets[instance_id] = rune_set
	return create(rune_sets)
