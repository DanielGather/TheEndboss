class_name BossLootClaim
extends RefCounted
## Entscheidung "darf dieses Beuteteil ins Lager?" - rein und ohne Seiteneffekte (bossLootClaim.ts
## in TheIdle, Regel 5). In der Referenz ruft die Edge Function claim-boss-loot das auf und schreibt
## erst bei einem gültigen Ergebnis in den Spielstand; hier tut das `GameState` (Phase 5,
## `claim_boss_loot`) und der `SaveService` speichert.


## Legt das gewählte Beuteteil an die erste freie Stelle im Lager. Gültig ist nur ein Item aus der
## Beutetabelle des Bosses (auch eines mit `drop_chance` 0 - ob es angeboten wurde, prüft niemand).
## Ändert den Eingang nicht. `instance_id` kommt von außen, damit die Funktion deterministisch
## bleibt. Erfolg ist ein `BossLootClaimPlan`. Fehlschlag, in dieser Reihenfolge:
## BOSS_LOOT_UNKNOWN_BOSS, BOSS_LOOT_ITEM_NOT_DROPPABLE, BOSS_LOOT_NO_STORAGE_SPACE (dann geht das
## Item nicht verloren, der Aufrufer behält das Angebot).
static func plan_boss_loot_claim(
	storage_grid: Array[GridItemEntry],
	boss_id: String,
	item_id: String,
	instance_id: String,
	game_content: GameContent
) -> Outcome:
	var loot_table := game_content.get_boss_loot_table(boss_id)
	if loot_table == null:
		return Outcome.failure(ErrorCodes.BOSS_LOOT_UNKNOWN_BOSS, "Dieser Boss hat keine Beute.")

	if not loot_table.has_drop(item_id):
		return Outcome.failure(
			ErrorCodes.BOSS_LOOT_ITEM_NOT_DROPPABLE,
			"Dieses Item gehört nicht zur Beute dieses Bosses."
		)

	var addition := InventoryGrid.add_item_with_full_failure(
		storage_grid,
		game_content.inventory_grid_config.storage_grid_size,
		game_content.get_equipment_shapes_by_item_id(),
		item_id,
		instance_id,
		ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE,
		"Im Lager ist kein Platz mehr für dieses Item."
	)
	if not addition.is_ok:
		return addition

	return BossLootClaimPlan.create((addition as GridAddition).entries)
