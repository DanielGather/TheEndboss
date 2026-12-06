class_name DebugGearPiece
extends Outcome
## Das Dev-Werkzeug „Stück mit Werten“ (Item-Umbau Teil 1, Etappe 11): baut aus den gewählten Werten
## ein Stück, wie es auch fallen könnte. Grundwert aus den Grundwerten des Pools der Item-Art, genau
## zwei verschiedene Affixe aus seinen Affixen (keiner gleich dem Grundwert), Stückzahl-Affixe ohne
## Tier, alle anderen mit Tier; Sockel nur an Teilen mit Sockeln und höchstens `max_sockets`. Die
## Herkunft kommt aus `GearOrigin`. Ob ein Stückzahl-Affix auf Stufe 1 seiner Quelle schon fallen
## kann, prüft es bewusst nicht: Das Werkzeug soll jeden Affix ausprobieren lassen. Reine Funktion
## (Regel 5); ein Fehlschlag ist `GEAR_DEBUG_INVALID_PIECE`.

## Das gebaute Stück.
var item_affixes: ItemAffixes


func _init() -> void:
	super(true, "", "")


## Das Stück aus diesen Werten (Erfolg mit `item_affixes`) oder der erste Grund, warum es so nicht
## geht.
static func plan(
	item_id: String,
	base: RolledAffix,
	affixes: Array[RolledAffix],
	socket_count: int,
	content: GameContent
) -> Outcome:
	var equipment := content.get_item(item_id) as GridEquipmentItemDef
	if equipment == null or not GearAffixConfig.GEAR_SLOTS.has(equipment.equipment_slot):
		return _reject('"%s" ist kein Rüstungs- oder Schmuckstück.' % item_id)
	var config := content.gear_affixes
	var pool := config.get_pool(equipment.equipment_slot) if config != null else null
	var origin := GearOrigin.find_for_item(item_id, content)
	if pool == null or origin == null:
		return _reject('"%s" hat keinen Pool oder keine Herkunft.' % item_id)
	if not _has_entry(pool.base_values, base.affix_id):
		return _reject('"%s" ist kein Grundwert dieser Item-Art.' % base.affix_id)
	if affixes.size() != GearAffixConfig.AFFIXES_PER_PIECE:
		return _reject("Ein Stück braucht %d Affixe." % GearAffixConfig.AFFIXES_PER_PIECE)
	var used_ids: Array[StringName] = [base.affix_id]
	for rolled in affixes:
		if used_ids.has(rolled.affix_id):
			return _reject('"%s" steht doppelt auf dem Stück.' % rolled.affix_id)
		if not _has_entry(pool.affixes, rolled.affix_id):
			return _reject('"%s" ist kein Affix dieser Item-Art.' % rolled.affix_id)
		used_ids.append(rolled.affix_id)
	var socket_limit := 0
	if content.socket_config.socket_slots.has(equipment.equipment_slot):
		socket_limit = content.socket_config.max_sockets
	if socket_count < 0 or socket_count > socket_limit:
		return _reject("Dieses Teil kann 0 bis %d Sockel haben." % socket_limit)
	var piece := ItemAffixes.create(base, affixes, socket_count, origin.origin_id)
	var problem := GearAffixCheck.find_problem(piece, config)
	if not problem.is_empty():
		return _reject(problem)
	var planned := DebugGearPiece.new()
	planned.item_affixes = piece
	return planned


static func _has_entry(entries: Array[GearAffixPoolEntry], affix_id: StringName) -> bool:
	for entry in entries:
		if entry != null and entry.affix_id == affix_id:
			return true
	return false


static func _reject(reason: String) -> Outcome:
	return Outcome.failure(ErrorCodes.GEAR_DEBUG_INVALID_PIECE, reason)
