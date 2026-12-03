class_name RecipeMaterials
extends VBoxContainer
## Das benötigte Material eines Rezepts (RecipeMaterials.tsx in TheIdle): je Zutat Symbol, Name und
## `vorhanden / benötigt`, fehlendes in Rot. Gemeinsam für alle Rezept-Fenster. Der Baustein zeigt
## nur, was er bekommt, und kennt den `GameState` nicht.

const RecipeMaterialEntryScene = preload("res://src/ui/recipe_material_entry.tscn")


## Zeigt diese Zutaten. `available` ordnet jeder Item-ID die vorhandene Menge zu (fehlend = 0).
## `amount_format` (Platzhalter {needed}, {available}) ersetzt „vorhanden / benötigt“; leer = so.
func show_materials(
	inputs: Array[RecipeInput],
	game_content: GameContent,
	available: Dictionary[String, int],
	amount_format: String = ""
) -> void:
	while get_child_count() > inputs.size():
		var surplus_entry := get_child(get_child_count() - 1)
		remove_child(surplus_entry)
		surplus_entry.queue_free()
	while get_child_count() < inputs.size():
		add_child(RecipeMaterialEntryScene.instantiate())

	for input_index in inputs.size():
		var recipe_input := inputs[input_index]
		(get_child(input_index) as RecipeMaterialEntry).show_material(
			game_content.get_item(recipe_input.item_id),
			recipe_input.item_id,
			available.get(recipe_input.item_id, 0),
			recipe_input.quantity,
			amount_format
		)
