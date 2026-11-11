class_name BossLootClaimPlan
extends Outcome
## Erfolg von `BossLootClaim.plan_boss_loot_claim` (`{ ok: true, storageGrid }` in
## bossLootClaim.ts): Das gewählte Beuteteil darf ins Lager. Nur mit einem solchen Plan lässt sich
## `BossLootClaim.apply_boss_loot_claim` aufrufen.

## Das Lager mit dem Beuteteil am Ende. Das Lager im Zustand bleibt unverändert.
var holdings: ItemHoldings
## Instanz-ID des neuen Beuteteils (`boss-loot-<Zähler>`), schon im `storage_grid` eingetragen.
var instance_id: String


func _init() -> void:
	super(true, "", "")


static func create(holdings_result: ItemHoldings, new_instance_id: String) -> BossLootClaimPlan:
	assert(holdings_result != null, "Ein Plan braucht den Besitz nach der Abholung.")
	assert(not new_instance_id.is_empty(), "Ein Plan braucht die Instanz-ID des neuen Items.")
	var plan := BossLootClaimPlan.new()
	plan.holdings = holdings_result
	plan.instance_id = new_instance_id
	return plan
