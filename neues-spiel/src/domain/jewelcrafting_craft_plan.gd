class_name JewelcraftingCraftPlan
extends Outcome
## Erfolg von `JewelcraftingCraft.plan_jewelcrafting_craft`: Dieses Rezept darf jetzt hergestellt
## werden. Nur mit einem solchen Plan lässt sich `JewelcraftingCraft.apply_jewelcrafting_craft`
## aufrufen.

## Das Rezept, das hergestellt wird.
var recipe: JewelcraftingRecipeDef
## Das Lager mit dem neuen Rahmen am Ende (Instanz-ID `crafted-<Zähler>`). Das Lager im Zustand
## bleibt unverändert.
var storage_grid_with_item: Array[GridItemEntry] = []


func _init() -> void:
	super(true, "", "")


static func create(
	crafted_recipe: JewelcraftingRecipeDef, grid_entries: Array[GridItemEntry]
) -> JewelcraftingCraftPlan:
	assert(crafted_recipe != null, "Ein Plan braucht ein Rezept.")
	var plan := JewelcraftingCraftPlan.new()
	plan.recipe = crafted_recipe
	plan.storage_grid_with_item = grid_entries
	return plan
