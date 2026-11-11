class_name SmithingCraftPlan
extends Outcome
## Erfolg von `SmithingCraft.plan_smithing_craft` (`SmithingCraftPlanApproved` in smithingCraft.ts):
## Dieses Rezept darf jetzt hergestellt werden. Nur mit einem solchen Plan lässt sich
## `SmithingCraft.apply_smithing_craft` aufrufen.

## Das Rezept, das hergestellt wird.
var recipe: SmithingRecipeDef
## Das Lager mit dem neuen Stück am Ende (Instanz-ID `crafted-<Zähler>`). Das Lager im Zustand
## bleibt unverändert.
var holdings_after: ItemHoldings


func _init() -> void:
	super(true, "", "")


static func create(
	crafted_recipe: SmithingRecipeDef, holdings_result: ItemHoldings
) -> SmithingCraftPlan:
	assert(crafted_recipe != null, "Ein Plan braucht ein Rezept.")
	assert(holdings_result != null, "Ein Plan braucht den Besitz nach dem Herstellen.")
	var plan := SmithingCraftPlan.new()
	plan.recipe = crafted_recipe
	plan.holdings_after = holdings_result
	return plan
