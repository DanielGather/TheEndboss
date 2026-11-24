class_name EconomyState
extends RefCounted
## Was der Spieler an Gold hat und damit ausgebaut hat (PRD Gold 3.1, 3.4, 5): liegt in
## `MetaProgressionState.economy`, beide Resets leeren es wie das Inventar. Nach `create` nie
## verändert; jede Änderung gibt ein neues Objekt zurück.

## Das Gold des Spielers (nie negativ, ohne Obergrenze). Heißt nicht `gold`, weil das die
## Truhen-Stufe ist.
var gold_amount: int = 0
## Ausbaustufe je Tasche (Instanz-ID -> Stufe über 0).
var bag_upgrades: Dictionary[String, int] = {}
## Ausbaustufe des Lagers (0 = nicht ausgebaut).
var storage_upgrade_level: int = 0


static func create(
	gold: int, bag_levels: Dictionary[String, int] = {}, storage_level: int = 0
) -> EconomyState:
	assert(gold >= 0, "Gold ist nie negativ: %d" % gold)
	assert(storage_level >= 0, "Die Lager-Stufe ist nie negativ: %d" % storage_level)
	var state := EconomyState.new()
	state.gold_amount = gold
	state.bag_upgrades = bag_levels.duplicate()
	state.storage_upgrade_level = storage_level
	return state


static func create_empty() -> EconomyState:
	return create(0)


## Dieser Stand mit diesem Gold.
func with_gold(gold: int) -> EconomyState:
	return create(gold, bag_upgrades, storage_upgrade_level)


## Dieser Stand mit dieser Ausbaustufe des Lagers (`ContainerIds.STORAGE`) oder einer Tasche.
func with_upgrade_level(container_id: String, level: int) -> EconomyState:
	if container_id == ContainerIds.STORAGE:
		return create(gold_amount, bag_upgrades, level)
	var levels: Dictionary[String, int] = bag_upgrades.duplicate()
	levels[container_id] = level
	return create(gold_amount, levels, storage_upgrade_level)


## Dieser Stand ohne den Ausbau dieser Tasche (zerstört).
func without_bag(bag_instance_id: String) -> EconomyState:
	var levels: Dictionary[String, int] = bag_upgrades.duplicate()
	levels.erase(bag_instance_id)
	return create(gold_amount, levels, storage_upgrade_level)


func to_dict() -> Dictionary:
	var levels := {}
	for instance_id in bag_upgrades:
		levels[instance_id] = bag_upgrades[instance_id]
	return {
		"gold_amount": gold_amount,
		"bag_upgrades": levels,
		"storage_upgrade_level": storage_upgrade_level,
	}


## Aus dem Dokument; `null`, wenn Schlüssel fehlen oder Zahlen keine ganzen Zahlen ab 0 sind.
static func from_dict(raw: Variant) -> EconomyState:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document := raw as Dictionary
	if not document.has_all(["gold_amount", "bag_upgrades", "storage_upgrade_level"]):
		return null
	if document.size() != 3 or typeof(document["bag_upgrades"]) != TYPE_DICTIONARY:
		return null
	if not _is_count(document["gold_amount"]) or not _is_count(document["storage_upgrade_level"]):
		return null
	var levels: Dictionary[String, int] = {}
	var raw_levels := document["bag_upgrades"] as Dictionary
	for instance_id: Variant in raw_levels:
		if typeof(instance_id) != TYPE_STRING or not _is_count(raw_levels[instance_id]):
			return null
		levels[instance_id] = int(raw_levels[instance_id])
	return create(int(document["gold_amount"]), levels, int(document["storage_upgrade_level"]))


## Eine ganze Zahl ab 0, wie sie JSON liefert (auch als Fließkommazahl)?
static func _is_count(raw: Variant) -> bool:
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	var number := float(raw)
	return is_finite(number) and number >= 0.0 and number == floorf(number)
