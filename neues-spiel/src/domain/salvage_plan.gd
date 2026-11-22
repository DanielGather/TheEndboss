class_name SalvagePlan
extends Outcome
## Erfolg von `ItemSalvage.plan_salvage`: Diese Stücke dürfen eingeschmolzen werden. Nur mit einem
## solchen Plan lässt sich `ItemSalvage.apply_salvage` aufrufen.

## Die eingeschmolzenen Instanzen, ohne Doppelte.
var instance_ids: Array[String] = []
## Was alle zusammen zurückgeben.
var total_yield: SalvageYield
## Der Besitz ohne die Stücke, mit Barren und Essenz in Taschen und Lager. Der Besitz im Zustand
## bleibt unverändert.
var holdings_after: ItemHoldings


func _init() -> void:
	super(true, "", "")


static func create(
	salvaged_ids: Array[String], salvage_yield: SalvageYield, holdings_result: ItemHoldings
) -> SalvagePlan:
	assert(salvage_yield != null, "Ein Plan braucht den Ertrag.")
	assert(holdings_result != null, "Ein Plan braucht den Besitz nach dem Einschmelzen.")
	var plan := SalvagePlan.new()
	plan.instance_ids = salvaged_ids
	plan.total_yield = salvage_yield
	plan.holdings_after = holdings_result
	return plan
