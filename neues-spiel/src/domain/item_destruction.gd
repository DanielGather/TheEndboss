class_name ItemDestruction
extends RefCounted
## Regeln fürs Zerstören von Ausrüstung im Inventar (neu, nicht in TheIdle): Der Spieler räumt auf
## und wirft eine Item-Instanz aus dem aktiven Raster oder dem Lager weg. Zwei reine Schritte wie
## beim Verbessern (`ItemUpgrade`):
##   1. `plan_item_destruction`  - ENTSCHEIDUNG: liegt die Instanz in einem der beiden Raster?
##   2. `apply_item_destruction` - AKTION: Instanz und ihre Upgrade-Stufe entfernen.
## Es gibt nichts zurück (kein Material, keine Erstattung für Upgrades). Zustand und Speichern
## gehören `GameState`.


## Entscheidet, ob die Instanz zerstört werden darf. Fehlschlag: ITEM_DESTROY_UNKNOWN_INSTANCE (sie
## liegt in keinem Raster).
static func plan_item_destruction(state: ItemUpgradeState, instance_id: String) -> Outcome:
	if (
		_has_instance(state.active_grid, instance_id)
		or _has_instance(state.storage_grid, instance_id)
	):
		return Outcome.success()
	return Outcome.failure(
		ErrorCodes.ITEM_DESTROY_UNKNOWN_INSTANCE, "Dieses Item liegt in keinem der beiden Raster."
	)


## Führt die Zerstörung aus: nimmt die Instanz aus beiden Rastern und streicht ihre Upgrade-Stufe.
## Gibt den neuen Zustand zurück; der übergebene bleibt unverändert, das Inventar ist dasselbe.
static func apply_item_destruction(
	state: ItemUpgradeState, instance_id: String
) -> ItemUpgradeState:
	var item_upgrades: Dictionary[String, int] = state.item_upgrades.duplicate()
	item_upgrades.erase(instance_id)
	return ItemUpgradeState.create(
		state.inventory,
		_without_instance(state.active_grid, instance_id),
		_without_instance(state.storage_grid, instance_id),
		item_upgrades
	)


static func _has_instance(entries: Array[GridItemEntry], instance_id: String) -> bool:
	for grid_entry in entries:
		if grid_entry.instance_id == instance_id:
			return true
	return false


static func _without_instance(
	entries: Array[GridItemEntry], instance_id: String
) -> Array[GridItemEntry]:
	var remaining_entries: Array[GridItemEntry] = []
	for grid_entry in entries:
		if grid_entry.instance_id != instance_id:
			remaining_entries.append(grid_entry)
	return remaining_entries
