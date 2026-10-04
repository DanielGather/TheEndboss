class_name RecipeList
extends VBoxContainer
## Die linke Spalte der Rezept-Fenster (RecipeList.tsx in TheIdle): alle Rezepte mit Symbol, Name
## und Level; ein Klick wählt das Rezept (die Detail-Spalte daneben zeigt dann die Einzelheiten).
## Rechts im Eintrag steht, wie viel vom Ergebnis-Item im Besitz ist. Gemeinsam für Schmelze,
## Schmiede, ... Die Liste braucht nur, was jedes Rezept hat: ID, Ergebnis-Item und
## Freischalt-Level.
##
## Die Liste zeigt nur, was sie bekommt (`show_recipes`), und kennt den `GameState` nicht. Die
## Einträge bleiben erhalten, solange die Zahl der Rezepte gleich bleibt (der Fokus geht nicht
## verloren, wenn sich ein Bestand ändert).

## Ein Rezept wurde gewählt.
signal recipe_selected(recipe_id: String)

const RecipeListEntryScene = preload("res://src/ui/recipe_list_entry.tscn")

## Breite der Liste.
@export var ui_config: RecipeUiConfig


func _ready() -> void:
	custom_minimum_size.x = ui_config.list_width_px


## Zeigt diese Rezepte. `owned_quantities` ordnet jeder Item-ID die Menge im Besitz zu (fehlend =
## 0); `selected_recipe_id` ist das gewählte Rezept (leer = keins). Ein Rezept, dessen Ergebnis-Item
## es nicht gibt, wird übersprungen.
func show_recipes(
	recipes: Array[RecipeDef],
	game_content: GameContent,
	skill_level: int,
	owned_quantities: Dictionary[String, int],
	selected_recipe_id: String
) -> void:
	var shown_recipes: Array[RecipeDef] = []
	for recipe in recipes:
		if game_content.get_item(recipe.output_item_id) != null:
			shown_recipes.append(recipe)

	_set_entry_count(shown_recipes.size())
	for entry_index in shown_recipes.size():
		var recipe := shown_recipes[entry_index]
		(get_child(entry_index) as RecipeListEntry).show_recipe(
			recipe,
			game_content.get_item(recipe.output_item_id),
			skill_level < recipe.required_level,
			owned_quantities.get(recipe.output_item_id, 0),
			recipe.id == selected_recipe_id
		)


func _set_entry_count(entry_count: int) -> void:
	while get_child_count() > entry_count:
		var surplus_entry := get_child(get_child_count() - 1)
		remove_child(surplus_entry)
		surplus_entry.queue_free()
	while get_child_count() < entry_count:
		var new_entry := RecipeListEntryScene.instantiate() as RecipeListEntry
		new_entry.recipe_chosen.connect(_on_recipe_chosen)
		add_child(new_entry)


## Markiert nur den angeklickten Eintrag und meldet die Wahl.
func _on_recipe_chosen(recipe_id: String) -> void:
	for child in get_children():
		var entry := child as RecipeListEntry
		entry.set_marked(entry.get_recipe_id() == recipe_id)
	recipe_selected.emit(recipe_id)
