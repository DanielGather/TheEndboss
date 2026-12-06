class_name GearAffixStore
extends RefCounted
## Die gewürfelten Werte aller Rüstungs- und Schmuckstücke des Spielstands, je Instanz-ID (PRD
## Item-Affixe 6.2). Liegt in `MetaProgressionState.gear` (`SaveData` ist an der gdlint-Grenze);
## Verkaufen, Einschmelzen und Zerstören vergessen ein Stück, beide Resets leeren alles. Nach
## `create_empty` und den `with…`-Funktionen nie verändert.

## Instanz-ID → was das Stück trägt.
var pieces: Dictionary[String, ItemAffixes] = {}


static func create_empty() -> GearAffixStore:
	return GearAffixStore.new()


## Was dieses Stück trägt, oder `null` (kein gewürfeltes Stück).
func get_affixes(instance_id: String) -> ItemAffixes:
	return pieces.get(instance_id, null)


## Dieser Stand mit diesem Stück (neu oder ersetzt).
func with_piece(instance_id: String, item_affixes: ItemAffixes) -> GearAffixStore:
	var store := _copy()
	store.pieces[instance_id] = item_affixes
	return store


## Dieser Stand ohne diese Stücke (verkauft, eingeschmolzen, zerstört).
func without_pieces(instance_ids: Array[String]) -> GearAffixStore:
	var store := _copy()
	for instance_id in instance_ids:
		store.pieces.erase(instance_id)
	return store


func to_dict() -> Dictionary:
	var document := {}
	for instance_id in pieces:
		document[instance_id] = pieces[instance_id].to_dict()
	return document


## Aus dem Dokument; `null`, wenn ein Eintrag nicht passt.
static func from_dict(raw: Variant) -> GearAffixStore:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var store := GearAffixStore.new()
	var document := raw as Dictionary
	for instance_id: Variant in document:
		var item_affixes := ItemAffixes.from_dict(document[instance_id])
		if typeof(instance_id) != TYPE_STRING or item_affixes == null:
			return null
		store.pieces[instance_id] = item_affixes
	return store


func _copy() -> GearAffixStore:
	var store := GearAffixStore.new()
	store.pieces = pieces.duplicate()
	return store
