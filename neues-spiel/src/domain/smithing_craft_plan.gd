class_name SmithingCraftPlan
extends Outcome
## Erfolg von `SmithingCraft.plan_smithing_craft` (`SmithingCraftPlanApproved` in smithingCraft.ts):
## Dieses Rezept darf jetzt hergestellt werden. Nur mit einem solchen Plan lässt sich
## `SmithingCraft.apply_smithing_craft` aufrufen.

## Das Rezept, das hergestellt wird.
var recipe: SmithingRecipeDef
## Das Lager mit dem neuen Stück am Ende (Instanz-ID `crafted-<Zähler>`). Das Lager im Zustand
## bleibt unverändert.
var storage_grid_with_item: Array[GridItemEntry] = []


func _init() -> void:
	super(true, "", "")


static func create(
	crafted_recipe: SmithingRecipeDef, grid_entries: Array[GridItemEntry]
) -> SmithingCraftPlan:
	assert(crafted_recipe != null, "Ein Plan braucht ein Rezept.")
	var plan := SmithingCraftPlan.new()
	plan.recipe = crafted_recipe
	plan.storage_grid_with_item = grid_entries
	return plan
