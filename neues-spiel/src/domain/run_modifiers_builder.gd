class_name RunModifiersBuilder
extends RefCounted
## Baut die `RunModifiers` eines Laufs aus seinen Quellen (PRD_Verbrauchsgueter_Verbannen 4.1):
## die eingesetzten Verbrauchsgüter und die Relikte im aktiven Raster (PRD_Sockel_Praegen 7). Rein.
## Relikt-Boni sind Lauf-Boni: Die Dungeon-Gewichtung gilt für sie nicht.


## Summe der Wirkungen der eingesetzten Verbrauchsgüter (ID -> Anzahl), je Verbrauchsgut höchstens
## `max_per_run`; unbekannte IDs und Anzahlen unter 1 zählen nicht. Dazu die wirkenden Relikte
## (`null` = keine).
static func build(
	used: Dictionary[String, int], catalog: ConsumableCatalog, relics: RelicEffectSet = null
) -> RunModifiers:
	var modifiers := RunModifiers.create_neutral()
	if relics != null:
		relics.apply_to(modifiers)
	for consumable_id in used:
		var consumable := catalog.get_consumable(consumable_id)
		if consumable == null:
			continue
		var count := clampi(used[consumable_id], 0, consumable.max_per_run)
		modifiers.extra_rerolls += consumable.extra_rerolls * count
		modifiers.extra_banishes += consumable.extra_banishes * count
		modifiers.start_level_ups += consumable.start_level_ups * count
	return modifiers


## Die Auswahl begrenzt auf Bestand und `max_per_run` (für Vorschlag und Verbrauch); IDs ohne
## Bestand fallen weg.
static func clamp_to_stock(
	wanted: Dictionary[String, int], stock: Dictionary[String, int], catalog: ConsumableCatalog
) -> Dictionary[String, int]:
	var clamped: Dictionary[String, int] = {}
	for consumable_id in wanted:
		var consumable := catalog.get_consumable(consumable_id)
		if consumable == null:
			continue
		var count := mini(
			wanted[consumable_id], mini(stock.get(consumable_id, 0), consumable.max_per_run)
		)
		if count > 0:
			clamped[consumable_id] = count
	return clamped
