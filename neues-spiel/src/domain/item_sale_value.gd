class_name ItemSaleValue
extends RefCounted
## Was ein Ausrüstungsstück beim Verkaufen an Gold bringt (PRD Gold 3.2). Rein (Regel 5); die Werte
## stehen in der `GoldConfig`.


## Grundwert mal Faktor der Qualität, abgerundet, mindestens 1. Der Grundwert ist die Summe der
## Materialien im Rezept des Stücks; Beute ohne Rezept hat einen eigenen.
static func get_value(item_id: String, tier: ItemQuality.Tier, game_content: GameContent) -> int:
	var config := game_content.gold_config
	var base_value: int = config.loot_values.get(item_id, 0)
	var recipe := ItemSalvage.find_recipe(item_id, game_content)
	if recipe != null:
		base_value = 0
		for recipe_input in recipe.inputs:
			var material_value: int = config.material_values.get(recipe_input.item_id, 0)
			base_value += recipe_input.quantity * material_value
	return maxi(1, floori(base_value * config.get_quality_factor(tier)))
