class_name ConsumableStock
extends RefCounted
## Der Bestand an Verbrauchsgütern (PRD_Verbrauchsgueter_Verbannen 4.3 und 4.4): Gutschrift aus der
## Beute (je Verbrauchsgut höchstens `max_stack`, der Rest verfällt) und Verbrauch beim Start. Rein;
## der Bestand steht als ID -> Anzahl im `MetaProgressionState`.

## Der neue Bestand nach einer Gutschrift.
var stock: Dictionary[String, int] = {}
## Was nicht mehr hineinpasste (ID -> Anzahl).
var lost: Dictionary[String, int] = {}


## Teilt Beute (ID -> Menge) in Verbrauchsgüter (zurückgegeben) und den Rest (`remaining`, bleibt
## Material).
static func split_off(
	loot: Dictionary[String, int], catalog: ConsumableCatalog, remaining: Dictionary[String, int]
) -> Dictionary[String, int]:
	var consumables: Dictionary[String, int] = {}
	for item_id in loot:
		if catalog.has_consumable(item_id):
			consumables[item_id] = loot[item_id]
		else:
			remaining[item_id] = loot[item_id]
	return consumables


## Schreibt Verbrauchsgüter gut, je ID höchstens `max_stack`.
static func add(
	current: Dictionary[String, int], gains: Dictionary[String, int], catalog: ConsumableCatalog
) -> ConsumableStock:
	var booking := ConsumableStock.new()
	booking.stock = current.duplicate()
	for consumable_id in gains:
		var before: int = booking.stock.get(consumable_id, 0)
		var after := mini(before + gains[consumable_id], catalog.max_stack)
		booking.stock[consumable_id] = after
		var overflow := before + gains[consumable_id] - after
		if overflow > 0:
			booking.lost[consumable_id] = overflow
	return booking


## Der Bestand nach dem Verbrauch beim Start (nie unter 0; leere Einträge fallen weg).
static func take(
	current: Dictionary[String, int], used: Dictionary[String, int]
) -> Dictionary[String, int]:
	var remaining := current.duplicate()
	for consumable_id in used:
		var left := maxi(0, int(remaining.get(consumable_id, 0)) - used[consumable_id])
		if left > 0:
			remaining[consumable_id] = left
		else:
			remaining.erase(consumable_id)
	return remaining
