class_name JewelcraftingRecipeDef
extends RecipeDef
## Ein Juwelier-Rezept (PRD Juwelier): Barren werden zu genau einem Rahmen (Ausrüstung mit
## `frame`), der im Lager-Raster landet. Ohne Produktionszeit. Schmuck stellt der Juwelier seit dem
## Item-Umbau nicht mehr her (PRD Item-Affixe 5): Er fällt im Dungeon.


func get_output_quantity() -> int:
	return 1


func describe_output_problem(output_item: ItemDef) -> String:
	var equipment := output_item as GridEquipmentItemDef
	if equipment != null and equipment.frame != null:
		return ""
	return 'output_item_id "%s" ist kein Rahmen.' % output_item.id
