class_name JewelcraftingCraftPlan
extends Outcome
## Erfolg von `JewelcraftingCraft.plan_jewelcrafting_craft`: Dieses Rezept darf jetzt hergestellt
## werden. Nur mit einem solchen Plan lässt sich `JewelcraftingCraft.apply_jewelcrafting_craft`
## aufrufen.

## Das Rezept, das hergestellt wird.
var recipe: JewelcraftingRecipeDef
## Das Lager mit dem neuen Rahmen am Ende (Instanz-ID `crafted-<Zähler>`). Das Lager im Zustand
## bleibt unverändert.
var holdings_after: ItemHoldings


func _init() -> void:
	super(true, "", "")


static func create(
	crafted_recipe: JewelcraftingRecipeDef, holdings_result: ItemHoldings
) -> JewelcraftingCraftPlan:
	assert(crafted_recipe != null, "Ein Plan braucht ein Rezept.")
	assert(holdings_result != null, "Ein Plan braucht den Besitz nach dem Herstellen.")
	var plan := JewelcraftingCraftPlan.new()
	plan.recipe = crafted_recipe
	plan.holdings_after = holdings_result
	return plan
