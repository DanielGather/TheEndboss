class_name VocationState
extends RefCounted
## Der Stand der Berufung im Spielstand (PRD Berufungen und Passivbaum 4.1): die gewählte Berufung
## und ihre vergebenen Knoten in der Reihenfolge der Vergabe. Die Punkte stehen nicht hier, sie
## kommen aus den Boss-Rekorden; ob die Knoten noch zählen (bekannt, verbunden, genug Punkte), prüft
## `VocationAllocation.get_allocated` beim Lesen. Nach `create` nie verändert.

## Die gewählte Berufung (`VocationDef.id`); leer = noch keine gewählt.
var vocation_id: StringName = &""
## Die vergebenen Knoten (`VocationNodeDef.id`), zuerst vergebene vorn.
var node_ids: PackedStringArray = PackedStringArray()


static func create(
	chosen_vocation_id: StringName, allocated_node_ids: PackedStringArray = PackedStringArray()
) -> VocationState:
	var state := VocationState.new()
	state.vocation_id = chosen_vocation_id
	state.node_ids = allocated_node_ids.duplicate()
	return state


## Noch keine Berufung gewählt.
static func create_empty() -> VocationState:
	return VocationState.new()


## Ist eine Berufung gewählt?
func has_vocation() -> bool:
	return vocation_id != &""


## Dieselbe Berufung mit diesen vergebenen Knoten.
func with_node_ids(allocated_node_ids: PackedStringArray) -> VocationState:
	return create(vocation_id, allocated_node_ids)


## Für das Dokument: {"vocation": ID, "nodes": [IDs]}.
func to_dict() -> Dictionary:
	return {"vocation": String(vocation_id), "nodes": Array(node_ids)}


## Aus dem Dokument (Gegenstück zu `to_dict`); null, wenn die Form nicht passt.
static func from_dict(raw: Variant) -> VocationState:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document := raw as Dictionary
	if document.size() != 2 or typeof(document.get("vocation")) != TYPE_STRING:
		return null
	if typeof(document.get("nodes")) != TYPE_ARRAY:
		return null
	var read_node_ids := PackedStringArray()
	for node_id: Variant in document["nodes"]:
		if typeof(node_id) != TYPE_STRING:
			return null
		read_node_ids.append(node_id)
	return create(StringName(document["vocation"] as String), read_node_ids)
