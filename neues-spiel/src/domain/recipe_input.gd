class_name RecipeInput
extends Resource
## Eine Zutat eines Rezepts: wie viel von welchem Item (RecipeInput in TheIdle). Steht als
## Sub-Resource in den Rezept-.tres.

@export_group("Zutat")
## ID des benötigten Items (siehe `ItemDef.id`).
@export var item_id: String = ""
## Benötigte Menge pro Herstellen. Muss größer als 0 sein.
@export var quantity: int = 1


static func create(required_item_id: String, required_quantity: int) -> RecipeInput:
	var recipe_input := RecipeInput.new()
	recipe_input.item_id = required_item_id
	recipe_input.quantity = required_quantity
	return recipe_input


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob das Item existiert, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.is_empty():
		problems.append("item_id fehlt.")
	if quantity <= 0:
		problems.append("quantity muss größer als 0 sein (ist %d)." % quantity)
	return problems
