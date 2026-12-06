class_name SmeltingRecipeDef
extends RecipeDef
## Ein Schmelz-Rezept (RecipeDef mit skill_type "smelting" in recipes.config.ts): Rohstoffe werden
## zu Barren, die Ausgabe landet als Menge im Inventar (`StackableItemDef`). Ohne Produktionszeit.

@export_group("Ergebnis")
## Wie viele Stück ein Herstellen ergibt. Größer als 0.
@export var output_quantity: int = 1


func get_output_quantity() -> int:
	return output_quantity


func describe_output_problem(output_item: ItemDef) -> String:
	# Ausrüstung lebt nur im Raster; ein Schmelz-Rezept ergibt eine Menge.
	if output_item is GridEquipmentItemDef:
		return (
			'output_item_id "%s" ist Ausrüstung - ein Schmelz-Rezept ergibt Material.'
			% output_item.id
		)
	return ""


func validate() -> Array[String]:
	var problems := super.validate()
	if output_quantity <= 0:
		problems.append("output_quantity muss größer als 0 sein (ist %d)." % output_quantity)
	return problems
