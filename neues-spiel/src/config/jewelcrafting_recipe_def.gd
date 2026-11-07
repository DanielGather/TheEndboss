class_name JewelcraftingRecipeDef
extends SmithingRecipeDef
## Ein Juwelier-Rezept (PRD Juwelier): Barren werden zu genau einem Rahmen oder (PRD Juwelier v2) zu
## einem Schmuckstück, das im Lager-Raster landet. Wie bei der Schmiede ohne Produktionszeit. Das
## Ergebnis muss ein Rahmen sein (Ausrüstung mit `frame`) oder Schmuck (Slot Ring oder Halskette).
## Andere Ausrüstung stellt nur die Schmiede her.

## Die Ausrüstungs-Arten, die der Juwelier außer Rahmen herstellen darf.
const JEWELRY_SLOTS: Array[GridEquipmentItemDef.EquipmentSlot] = [
	GridEquipmentItemDef.EquipmentSlot.RING,
	GridEquipmentItemDef.EquipmentSlot.NECK,
]


func get_skill_type() -> Skills.SkillType:
	return Skills.SkillType.JEWELCRAFTING


func describe_output_problem(output_item: ItemDef) -> String:
	var equipment := output_item as GridEquipmentItemDef
	if equipment != null and (equipment.frame != null or equipment.equipment_slot in JEWELRY_SLOTS):
		return ""
	return (
		'output_item_id "%s" ist weder Rahmen noch Schmuck (Ring oder Halskette).' % output_item.id
	)
