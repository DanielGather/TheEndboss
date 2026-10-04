class_name ItemUpgrade
extends RefCounted
## Regeln fürs Verbessern von Ausrüstung im Inventar (itemUpgrade.ts in TheIdle). Zwei reine
## Schritte, kein I/O (gleiches Muster wie die Herstell-Regeln):
##   1. `plan_item_upgrade`  - ENTSCHEIDUNG: darf diese Item-Instanz jetzt eine Stufe aufsteigen?
##      (Instanz vorhanden, Stufe noch frei, Material da)
##   2. `apply_item_upgrade` - AKTION: Material abziehen, Stufe hochzählen - nur mit einem gültigen
##      Plan aufrufbar.
## Die Stufe pro Instanz steht in `ItemUpgradeState.item_upgrades` (Instanz-ID -> Stufe, fehlend =
## 0), Kosten und Stärke pro Stufe in der `ItemUpgradeConfig`. Zustand und Speichern gehören
## `GameState` (Phase 5).


## Stufe einer Item-Instanz (0 = noch nie verbessert).
static func get_item_upgrade_level(
	item_upgrades: Dictionary[String, int], instance_id: String
) -> int:
	return item_upgrades.get(instance_id, 0)


## Summe der Schritt-Boni bis einschließlich `level` in Prozent (0 bei Stufe 0). Eine Stufe über der
## Config (z. B. nach einer Config-Kürzung) zählt nur bis zum letzten vorhandenen Schritt.
static func get_upgrade_bonus_percent(
	item_id: String, level: int, upgrade_config: ItemUpgradeConfig
) -> float:
	var steps := upgrade_config.get_steps(item_id)
	var total_percent := 0.0
	for step_index in clampi(level, 0, steps.size()):
		total_percent += steps[step_index].bonus_percent
	return total_percent


## Entscheidet, ob die Instanz eine Stufe aufsteigen darf. Erfolg ist ein `ItemUpgradePlan`, der den
## Schritt nennt. Fehlschlag, in dieser Reihenfolge: ITEM_UPGRADE_UNKNOWN_INSTANCE (liegt in keinem
## Raster), ITEM_UPGRADE_NOT_UPGRADABLE (keine Schritte), ITEM_UPGRADE_MAX_LEVEL (alle Stufen
## erreicht), ITEM_UPGRADE_MISSING_MATERIALS (Kosten des nächsten Schritts nicht im Inventar).
static func plan_item_upgrade(
	state: ItemUpgradeState, instance_id: String, upgrade_config: ItemUpgradeConfig
) -> Outcome:
	var grid_entry := _find_grid_entry(state, instance_id)
	if grid_entry == null:
		return Outcome.failure(
			ErrorCodes.ITEM_UPGRADE_UNKNOWN_INSTANCE,
			"Dieses Item liegt in keinem der beiden Raster."
		)

	var steps := upgrade_config.get_steps(grid_entry.item_id)
	if steps.is_empty():
		return Outcome.failure(
			ErrorCodes.ITEM_UPGRADE_NOT_UPGRADABLE, "Dieses Item lässt sich nicht verbessern."
		)

	var current_level := get_item_upgrade_level(state.item_upgrades, instance_id)
	if current_level >= steps.size():
		return Outcome.failure(
			ErrorCodes.ITEM_UPGRADE_MAX_LEVEL, "Dieses Item hat die höchste Stufe erreicht."
		)

	var step := steps[current_level]
	if not Eligibility.has_enough_inputs(step.cost, state.inventory):
		return Outcome.failure(ErrorCodes.ITEM_UPGRADE_MISSING_MATERIALS, "Nicht genug Material")

	return ItemUpgradePlan.create(instance_id, grid_entry.item_id, current_level + 1, step)


## Führt einen gültigen Plan aus: zieht die Kosten ab und setzt die Stufe der Instanz. Gibt den
## neuen Zustand zurück; der übergebene bleibt unverändert, die beiden Raster sind dieselben Listen.
static func apply_item_upgrade(state: ItemUpgradeState, plan: ItemUpgradePlan) -> ItemUpgradeState:
	var inventory: Dictionary[String, int] = state.inventory.duplicate()
	for cost_entry in plan.step.cost:
		inventory[cost_entry.item_id] -= cost_entry.quantity

	var item_upgrades: Dictionary[String, int] = state.item_upgrades.duplicate()
	item_upgrades[plan.instance_id] = plan.new_level
	return ItemUpgradeState.create(inventory, state.active_grid, state.storage_grid, item_upgrades)


## Die Instanz mit dieser ID, erst im aktiven Raster gesucht, dann im Lager. Null, wenn sie in
## keinem liegt.
static func _find_grid_entry(state: ItemUpgradeState, instance_id: String) -> GridItemEntry:
	for grid_entry in state.active_grid:
		if grid_entry.instance_id == instance_id:
			return grid_entry
	for grid_entry in state.storage_grid:
		if grid_entry.instance_id == instance_id:
			return grid_entry
	return null
