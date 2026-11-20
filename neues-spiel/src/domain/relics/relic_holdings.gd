class_name RelicHoldings
extends RefCounted
## Was der Spielstand über Relikte weiß (PRD_Sockel_Praegen 5.2 und 10): die Würfe der ungeprägten
## Relikte im Lager (Instanz -> Würfe; ihre Lage steht wie bei jedem Item im Raster), die geprägten
## Relikte je Item (Instanz -> Einträge in Sockel-Reihenfolge), die gefundenen Relikte, die noch
## keinen Platz im Lager hatten, und der Zähler der Instanz-IDs (`relic-N`). Steht im
## `MetaProgressionState`, weil `SaveData` an der gdlint-Grenze ist. Nach `create` nie verändert.

## Präfix der Instanz-IDs der Relikte im Lager.
const INSTANCE_ID_PREFIX: String = "relic-"
const _KEYS: Array[String] = ["relic_rolls", "item_sockets", "pending", "next_relic_number"]

## Würfe der ungeprägten Relikte im Lager (Instanz-ID -> Würfe).
var relic_rolls: Dictionary[String, PackedFloat32Array] = {}
## Geprägte Relikte je Item (Instanz-ID -> `Array[MintedRelic]`); ein Item ohne Eintrag hat freie
## Sockel.
var item_sockets: Dictionary[String, Array] = {}
## Gefundene Relikte ohne Platz im Lager, in Fund-Reihenfolge.
var pending: Array[MintedRelic] = []
## Die Nummer der nächsten Instanz-ID.
var next_relic_number: int = 0


static func create_empty() -> RelicHoldings:
	return RelicHoldings.new()


## Aus dem Spielstand; `null`, wenn der Eintrag nicht passt (falsche Schlüssel oder Typen, ein Wurf
## außerhalb von 0 bis 1, ein negativer Zähler). Ob die Relikte und Instanzen bekannt sind, prüft
## `SaveContentCheck`.
static func from_dict(raw: Variant) -> RelicHoldings:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document := raw as Dictionary
	if document.size() != _KEYS.size():
		return null
	for key in _KEYS:
		if not document.has(key):
			return null
	var holdings := RelicHoldings.new()
	var number: Variant = document["next_relic_number"]
	if typeof(number) not in [TYPE_INT, TYPE_FLOAT] or int(number) < 0:
		return null
	holdings.next_relic_number = int(number)
	if typeof(document["relic_rolls"]) != TYPE_DICTIONARY:
		return null
	for instance_id: Variant in document["relic_rolls"]:
		var rolls_t: Variant = MintedRelic.read_rolls(document["relic_rolls"][instance_id])
		if typeof(instance_id) != TYPE_STRING or rolls_t == null:
			return null
		holdings.relic_rolls[instance_id] = rolls_t
	if typeof(document["item_sockets"]) != TYPE_DICTIONARY:
		return null
	for instance_id: Variant in document["item_sockets"]:
		var sockets: Variant = _read_minted_list(document["item_sockets"][instance_id])
		if typeof(instance_id) != TYPE_STRING or sockets == null:
			return null
		holdings.item_sockets[instance_id] = sockets
	var pending_list: Variant = _read_minted_list(document["pending"])
	if pending_list == null:
		return null
	holdings.pending.assign(pending_list)
	return holdings


## Für den Spielstand.
func to_dict() -> Dictionary:
	var rolls := {}
	for instance_id in relic_rolls:
		rolls[instance_id] = Array(relic_rolls[instance_id])
	var sockets := {}
	for instance_id in item_sockets:
		sockets[instance_id] = _minted_to_array(get_sockets(instance_id))
	return {
		"relic_rolls": rolls,
		"item_sockets": sockets,
		"pending": _minted_to_array(pending),
		"next_relic_number": next_relic_number,
	}


## Die geprägten Relikte dieses Items in Sockel-Reihenfolge (leer = keins).
func get_sockets(instance_id: String) -> Array[MintedRelic]:
	var sockets: Array[MintedRelic] = []
	sockets.assign(item_sockets.get(instance_id, []))
	return sockets


## Wie viele Sockel die geprägten Relikte dieses Items belegen.
func get_used_sockets(instance_id: String, catalog: RelicCatalog) -> int:
	var used := 0
	for minted in get_sockets(instance_id):
		var relic := catalog.get_relic(minted.relic_id)
		used += relic.socket_cost() if relic != null else 1
	return used


## Diese Holdings mit einem neuen ungeprägten Relikt (`instance_id` aus `next_instance_id`).
func with_new_relic(instance_id: String, rolls_t: PackedFloat32Array) -> RelicHoldings:
	var holdings := _copy()
	holdings.relic_rolls[instance_id] = rolls_t.duplicate()
	holdings.next_relic_number += 1
	return holdings


## Die nächste freie Instanz-ID.
func next_instance_id() -> String:
	return INSTANCE_ID_PREFIX + str(next_relic_number)


## Ohne das ungeprägte Relikt dieser Instanz (geprägt oder zerstört).
func without_relic(instance_id: String) -> RelicHoldings:
	var holdings := _copy()
	holdings.relic_rolls.erase(instance_id)
	return holdings


## Mit diesen geprägten Relikten an diesem Item (leer = alle Sockel frei).
func with_sockets(instance_id: String, sockets: Array[MintedRelic]) -> RelicHoldings:
	var holdings := _copy()
	if sockets.is_empty():
		holdings.item_sockets.erase(instance_id)
	else:
		holdings.item_sockets[instance_id] = sockets.duplicate()
	return holdings


## Mit diesen wartenden Funden.
func with_pending(new_pending: Array[MintedRelic]) -> RelicHoldings:
	var holdings := _copy()
	holdings.pending = new_pending.duplicate()
	return holdings


func _copy() -> RelicHoldings:
	var holdings := RelicHoldings.new()
	holdings.relic_rolls = relic_rolls.duplicate()
	holdings.item_sockets = item_sockets.duplicate()
	holdings.pending = pending.duplicate()
	holdings.next_relic_number = next_relic_number
	return holdings


static func _read_minted_list(raw: Variant) -> Variant:
	if typeof(raw) != TYPE_ARRAY:
		return null
	var minted_list: Array[MintedRelic] = []
	for raw_minted: Variant in raw:
		var minted := MintedRelic.from_dict(raw_minted)
		if minted == null:
			return null
		minted_list.append(minted)
	return minted_list


static func _minted_to_array(minted_list: Array[MintedRelic]) -> Array:
	var written: Array = []
	for minted in minted_list:
		written.append(minted.to_dict())
	return written
