class_name BossLootClaim
extends RefCounted
## Boss-Beute abholen (bossLootClaim.ts in TheIdle, Regel 5). Zwei reine Schritte, kein I/O:
##   1. `plan_boss_loot_claim`  - ENTSCHEIDUNG: darf dieses Beuteteil ins Lager?
##   2. `apply_boss_loot_claim` - AKTION: neues Lager übernehmen und den Zähler der Instanz-IDs
##      erhöhen - nur mit einem gültigen Plan aufrufbar.
## In der Referenz ruft die Edge Function claim-boss-loot das auf und schreibt erst bei einem
## gültigen Ergebnis in den Spielstand (und vergibt `boss-loot-<uuid>`); hier tut das `GameState`
## (Phase 5, `claim_boss_loot`) und der `SaveService` speichert.

## Präfix der Instanz-IDs von Boss-Beute. Zusammen mit dem Zähler `boss_loot_claim_count` ergibt
## sich `boss-loot-<n>`; `SaveData.from_dict` prüft, dass keine ID mit diesem Präfix einen Zähler
## vorwegnimmt. (Beschluss 27: Kommt eine dritte Quelle für Ausrüstungs-Instanzen dazu, wird auf
## einen gemeinsamen Zähler umgestellt.)
const INSTANCE_ID_PREFIX: String = "boss-loot-"


## Legt das gewählte Beuteteil an die erste freie Stelle im Lager. Gültig ist nur ein Item aus der
## Beutetabelle des Bosses (auch eines mit `drop_chance` 0 - ob es angeboten wurde, prüft niemand).
## Die Instanz-ID ist `boss-loot-<Zähler>` und eindeutig, weil der Zähler nie sinkt; sie ist nicht
## von `crafted-<n>` der Schmiede zu verwechseln. Ändert den Zustand nicht. Erfolg ist ein
## `BossLootClaimPlan`. Fehlschlag, in dieser Reihenfolge: BOSS_LOOT_UNKNOWN_BOSS,
## BOSS_LOOT_ITEM_NOT_DROPPABLE, BOSS_LOOT_NO_STORAGE_SPACE (dann geht das Item nicht verloren, der
## Aufrufer behält das Angebot, und der Zähler bleibt).
static func plan_boss_loot_claim(
	state: BossLootClaimState, boss_id: String, item_id: String, game_content: GameContent
) -> Outcome:
	var loot_table := game_content.get_boss_loot_table(boss_id)
	if loot_table == null:
		return Outcome.failure(ErrorCodes.BOSS_LOOT_UNKNOWN_BOSS, "Dieser Boss hat keine Beute.")

	if not loot_table.has_drop(item_id):
		return Outcome.failure(
			ErrorCodes.BOSS_LOOT_ITEM_NOT_DROPPABLE,
			"Dieses Item gehört nicht zur Beute dieses Bosses."
		)

	var instance_id := "%s%d" % [INSTANCE_ID_PREFIX, state.boss_loot_claim_count]
	var addition := InventoryGrid.add_item_with_full_failure(
		state.storage_grid,
		game_content.inventory_grid_config.storage_grid_size,
		game_content.get_equipment_shapes_by_item_id(),
		item_id,
		instance_id,
		ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE,
		"Im Lager ist kein Platz mehr für dieses Item."
	)
	if not addition.is_ok:
		return addition

	return BossLootClaimPlan.create((addition as GridAddition).entries, instance_id)


## Führt einen gültigen Plan aus: übernimmt das Lager des Plans und zählt die Abholung. Gibt den
## neuen Zustand zurück; der übergebene bleibt unverändert.
static func apply_boss_loot_claim(
	state: BossLootClaimState, plan: BossLootClaimPlan
) -> BossLootClaimState:
	return BossLootClaimState.create(plan.storage_grid, state.boss_loot_claim_count + 1)
