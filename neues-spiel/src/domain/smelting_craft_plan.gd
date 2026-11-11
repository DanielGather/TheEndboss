class_name SmeltingCraftPlan
extends Outcome
## Erfolg von `SmeltingCraft.plan_smelting_craft`: Dieses Rezept darf jetzt hergestellt werden. Nur
## mit einem solchen Plan lässt sich `SmeltingCraft.apply_smelting_craft` aufrufen. (Das Gegenstück
## `SmithingCraftPlanApproved` der Schmiede gibt es in TheIdle, für das Schmelzen nicht.)

## Das Rezept, das hergestellt wird.
var recipe: SmeltingRecipeDef
## Das Mengen-Inventar nach dem Herstellen: Zutaten abgezogen, Ergebnis gebucht. Der Plan hat das
## Ergebnis schon in das Inventar gebucht (16-Slot-Regel), `apply` kann es also nicht mehr
## verwerfen. Das Inventar im Zustand bleibt unverändert.
var holdings_after: ItemHoldings


func _init() -> void:
	super(true, "", "")


static func create(
	crafted_recipe: SmeltingRecipeDef, holdings_result: ItemHoldings
) -> SmeltingCraftPlan:
	assert(crafted_recipe != null, "Ein Plan braucht ein Rezept.")
	assert(holdings_result != null, "Ein Plan braucht den Besitz nach dem Herstellen.")
	var plan := SmeltingCraftPlan.new()
	plan.recipe = crafted_recipe
	plan.holdings_after = holdings_result
	return plan
