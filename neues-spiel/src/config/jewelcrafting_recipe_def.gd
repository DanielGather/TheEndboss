class_name JewelcraftingRecipeDef
extends SmithingRecipeDef
## Ein Juwelier-Rezept (PRD Juwelier): Barren werden zu genau einem Rahmen, der im Lager-Raster
## landet. Wie bei der Schmiede ohne Produktionszeit. Das Ergebnis muss ein Rahmen sein, also eine
## Ausrüstung mit `frame`.


func get_skill_type() -> Skills.SkillType:
	return Skills.SkillType.JEWELCRAFTING


func describe_output_problem(output_item: ItemDef) -> String:
	var equipment := output_item as GridEquipmentItemDef
	if equipment == null or equipment.frame == null:
		return 'output_item_id "%s" ist kein Rahmen.' % output_item.id
	return ""
