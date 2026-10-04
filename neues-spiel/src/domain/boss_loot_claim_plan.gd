class_name BossLootClaimPlan
extends Outcome
## Erfolg von `BossLootClaim.plan_boss_loot_claim` (`{ ok: true, storageGrid }` in
## bossLootClaim.ts): Das gewählte Beuteteil darf ins Lager. `GameState` ersetzt sein Lager durch
## `storage_grid`.

## Das Lager mit dem Beuteteil am Ende. Das Lager, das der Entscheidung übergeben wurde, bleibt
## unverändert.
var storage_grid: Array[GridItemEntry] = []


func _init() -> void:
	super(true, "", "")


static func create(grid_entries: Array[GridItemEntry]) -> BossLootClaimPlan:
	var plan := BossLootClaimPlan.new()
	plan.storage_grid = grid_entries
	return plan
