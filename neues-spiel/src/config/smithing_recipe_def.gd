class_name SmithingRecipeDef
extends RecipeDef
## Ein Schmiede-Rezept (SmithingRecipeDef in smithingRecipes.config.ts): Barren werden zu genau
## einem Ausrüstungsstück (`GridEquipmentItemDef`), das im Lager-Raster landet. Ohne
## Produktionszeit.


func get_skill_type() -> Skills.SkillType:
	return Skills.SkillType.SMITHING


func get_output_quantity() -> int:
	return 1


func describe_output_problem(output_item: ItemDef) -> String:
	if not output_item is GridEquipmentItemDef:
		return 'output_item_id "%s" ist kein Ausrüstungs-Item.' % output_item.id
	return ""
