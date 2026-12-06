class_name RecipeList
extends VBoxContainer
## Die linke Spalte der Rezept-Fenster (RecipeList.tsx in TheIdle): alle Rezepte mit Symbol und
## Name (ein gesperrtes mit seinem Grund); ein Klick wählt das Rezept (die Detail-Spalte daneben
## zeigt dann die Einzelheiten).
## Rechts im Eintrag steht, wie viel vom Ergebnis-Item im Besitz ist. Gemeinsam für Schmelze,
## Schmiede, ... Die Liste braucht nur, was jedes Rezept hat: ID und Ergebnis-Item.
##
## Die Liste zeigt nur, was sie bekommt (`show_recipes`), und kennt den `GameState` nicht. Die
## Einträge bleiben erhalten, solange die Zahl der Rezepte gleich bleibt (der Fokus geht nicht
## verloren, wenn sich ein Bestand ändert).
##
## Optional gruppiert: `section_titles` hat einen Titel je Rezept; wechselt der Titel, steht vor dem
## Rezept eine Zwischenüberschrift (Juwelier: Groß, Klein, Mehrfach). Ohne Titel besteht die Liste
## nur aus Einträgen, wie bei Schmelze und Schmiede.

## Ein Rezept wurde gewählt.
signal recipe_selected(recipe_id: String)

const RecipeListEntryScene = preload("res://src/ui/recipe_list_entry.tscn")

## Breite der Liste.
@export var ui_config: RecipeUiConfig

var _entries: Array[RecipeListEntry] = []
var _headings: Array[Label] = []


func _ready() -> void:
	custom_minimum_size.x = ui_config.list_width_px


## Zeigt diese Rezepte. `owned_quantities` ordnet jeder Item-ID die Menge im Besitz zu (fehlend =
## 0); `lock_texts` nennt je Rezept-ID den Grund eines gesperrten Rezepts (fehlend = frei);
## `selected_recipe_id` ist das gewählte Rezept (leer = keins). Ein Rezept, dessen Ergebnis-Item
## es nicht gibt, wird übersprungen. `section_titles` (leer = keine Gruppen) hat einen Titel je
## Rezept in `recipes`.
func show_recipes(
	recipes: Array[RecipeDef],
	game_content: GameContent,
	lock_texts: Dictionary[String, String],
	owned_quantities: Dictionary[String, int],
	selected_recipe_id: String,
	section_titles: Array[String] = []
) -> void:
	var shown_recipes: Array[RecipeDef] = []
	var shown_titles: Array[String] = []
	for recipe_index in recipes.size():
		if game_content.get_item(recipes[recipe_index].output_item_id) == null:
			continue
		shown_recipes.append(recipes[recipe_index])
		if recipe_index < section_titles.size():
			shown_titles.append(section_titles[recipe_index])
		else:
			shown_titles.append("")

	_set_entry_count(shown_recipes.size())
	for entry_index in shown_recipes.size():
		var recipe := shown_recipes[entry_index]
		_entries[entry_index].show_recipe(
			recipe,
			game_content.get_item(recipe.output_item_id),
			lock_texts.get(recipe.id, ""),
			owned_quantities.get(recipe.output_item_id, 0),
			recipe.id == selected_recipe_id
		)
	_arrange_sections(shown_titles)


func _set_entry_count(entry_count: int) -> void:
	while _entries.size() > entry_count:
		var surplus_entry: RecipeListEntry = _entries.pop_back()
		remove_child(surplus_entry)
		surplus_entry.queue_free()
	while _entries.size() < entry_count:
		var new_entry := RecipeListEntryScene.instantiate() as RecipeListEntry
		new_entry.recipe_chosen.connect(_on_recipe_chosen)
		add_child(new_entry)
		_entries.append(new_entry)


## Legt die Zwischenüberschriften vor das erste Rezept jedes neuen Titels und ordnet alles der
## Reihe nach. Ohne Titel bleibt es bei den Einträgen.
func _arrange_sections(titles: Array[String]) -> void:
	var child_index := 0
	var heading_count := 0
	var previous_title := ""
	for entry_index in _entries.size():
		var title := titles[entry_index]
		if not title.is_empty() and title != previous_title:
			var heading := _get_heading(heading_count)
			heading.text = title.to_upper()
			move_child(heading, child_index)
			child_index += 1
			heading_count += 1
		previous_title = title
		move_child(_entries[entry_index], child_index)
		child_index += 1

	while _headings.size() > heading_count:
		var surplus_heading: Label = _headings.pop_back()
		remove_child(surplus_heading)
		surplus_heading.queue_free()


func _get_heading(heading_index: int) -> Label:
	while _headings.size() <= heading_index:
		var new_heading := Label.new()
		new_heading.theme_type_variation = &"DimLabel"
		add_child(new_heading)
		_headings.append(new_heading)
	return _headings[heading_index]


## Markiert nur den angeklickten Eintrag und meldet die Wahl.
func _on_recipe_chosen(recipe_id: String) -> void:
	for entry in _entries:
		entry.set_marked(entry.get_recipe_id() == recipe_id)
	recipe_selected.emit(recipe_id)
