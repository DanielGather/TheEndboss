class_name GearAffixStore
extends RefCounted
## Alles, was der Spielstand über gefundene Ausrüstung weiß (PRD Item-Affixe 6.2): die gewürfelten
## Werte aller Rüstungs- und Schmuckstücke je Instanz-ID, die Funde, die noch auf Platz im Lager
## warten, der Zähler der Instanz-IDs und wie viele Start-Teile die Figur schon bekommen hat. Liegt
## in `MetaProgressionState.gear` (`SaveData` ist an der gdlint-Grenze); Verkaufen, Einschmelzen und
## Zerstören vergessen ein Stück, beide Resets leeren alles. Nach `create_empty` und den
## `with…`-Funktionen nie verändert.

## Präfix der Instanz-IDs gefundener Ausrüstung (`loot-<n>`).
const INSTANCE_ID_PREFIX: String = "loot-"

## Instanz-ID → was das Stück trägt.
var pieces: Dictionary[String, ItemAffixes] = {}
## Funde, die noch keinen Platz im Lager hatten, in der Reihenfolge des Fundes.
var pending: Array[GearDrop] = []
## Die nächste freie Nummer für `loot-<n>`; jede Nummer wird nur einmal vergeben.
var next_number: int = 0
## Wie viele der sicheren Start-Teile die Figur schon gefunden hat (PRD 4.6).
var starter_granted: int = 0


static func create_empty() -> GearAffixStore:
	return GearAffixStore.new()


## Was dieses Stück trägt, oder `null` (kein gewürfeltes Stück).
func get_affixes(instance_id: String) -> ItemAffixes:
	return pieces.get(instance_id, null)


## Die Instanz-ID des nächsten gefundenen Stücks.
func next_instance_id() -> String:
	return "%s%d" % [INSTANCE_ID_PREFIX, next_number]


## Dieser Stand mit einem neu abgelegten Fund unter `next_instance_id()`; der Zähler rückt weiter.
## `item_affixes` ist `null` bei einem Stab (nichts gewürfelt).
func with_new_piece(instance_id: String, item_affixes: ItemAffixes) -> GearAffixStore:
	var store := _copy()
	if item_affixes != null:
		store.pieces[instance_id] = item_affixes
	store.next_number += 1
	return store


## Dieser Stand mit diesem Stück (neu oder ersetzt), ohne den Zähler zu bewegen.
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


## Dieser Stand mit diesen wartenden Funden.
func with_pending(waiting: Array[GearDrop]) -> GearAffixStore:
	var store := _copy()
	store.pending = waiting.duplicate()
	return store


## Dieser Stand mit so vielen gefundenen Start-Teilen.
func with_starter_granted(count: int) -> GearAffixStore:
	var store := _copy()
	store.starter_granted = count
	return store


func to_dict() -> Dictionary:
	var written_pieces := {}
	for instance_id in pieces:
		written_pieces[instance_id] = pieces[instance_id].to_dict()
	var written_pending: Array = []
	for drop in pending:
		written_pending.append(drop.to_dict())
	return {
		"pieces": written_pieces,
		"pending": written_pending,
		"next_number": next_number,
		"starter_granted": starter_granted,
	}


## Aus dem Dokument; `null`, wenn ein Eintrag nicht passt.
static func from_dict(raw: Variant) -> GearAffixStore:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document := raw as Dictionary
	var keys := ["pieces", "pending", "next_number", "starter_granted"]
	if document.size() != keys.size() or not document.has_all(keys):
		return null
	if typeof(document["pieces"]) != TYPE_DICTIONARY or typeof(document["pending"]) != TYPE_ARRAY:
		return null
	var store := GearAffixStore.new()
	var raw_pieces := document["pieces"] as Dictionary
	for instance_id: Variant in raw_pieces:
		var item_affixes := ItemAffixes.from_dict(raw_pieces[instance_id])
		if typeof(instance_id) != TYPE_STRING or item_affixes == null:
			return null
		store.pieces[instance_id] = item_affixes
	for raw_drop: Variant in document["pending"] as Array:
		var drop := GearDrop.from_dict(raw_drop)
		if drop == null:
			return null
		store.pending.append(drop)
	for count_name: String in ["next_number", "starter_granted"]:
		var raw_count: Variant = document[count_name]
		if typeof(raw_count) not in [TYPE_INT, TYPE_FLOAT] or float(raw_count) < 0.0:
			return null
		if float(raw_count) != floorf(float(raw_count)):
			return null
		store.set(count_name, int(raw_count))
	return store


func _copy() -> GearAffixStore:
	var store := GearAffixStore.new()
	store.pieces = pieces.duplicate()
	store.pending = pending.duplicate()
	store.next_number = next_number
	store.starter_granted = starter_granted
	return store
