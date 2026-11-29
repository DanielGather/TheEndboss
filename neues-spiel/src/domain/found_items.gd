class_name FoundItems
extends RefCounted
## Welche Beutestücke der Spieler schon gefunden hat (Daniel, 25.11.2026): Die Enzyklopädie verrät
## sie erst, wenn man sie einmal hatte. Herstellbare Ausrüstung zählt nicht dazu, ihre Rezepte sind
## offen. Reine Funktionen (Regel 5).


## Derselbe Stand, dazu jedes Beutestück gemerkt, das gerade in einem Container liegt; ohne Neues
## derselbe Stand.
static func record(save_data: SaveData, game_content: GameContent) -> SaveData:
	var hidden_ids := PackedStringArray()
	for item in get_hidden_items(save_data, game_content):
		hidden_ids.append(item.id)
	var found := save_data.meta_progression.found_item_ids.duplicate()
	for entry in save_data.get_all_grid_entries():
		if hidden_ids.has(entry.item_id) and not found.has(entry.item_id):
			found.append(entry.item_id)
	if found.size() == save_data.meta_progression.found_item_ids.size():
		return save_data
	return save_data.with_meta_progression(save_data.meta_progression.with_found_items(found))


## Die Namen der noch nie gefundenen Beutestücke (zum Verdecken, `InfoMask`).
static func get_hidden_names(save_data: SaveData, game_content: GameContent) -> Array[String]:
	var names: Array[String] = []
	for item in get_hidden_items(save_data, game_content):
		names.append(item.display_name)
	return names


## Die noch nie gefundenen Beutestücke.
static func get_hidden_items(
	save_data: SaveData, game_content: GameContent
) -> Array[GridEquipmentItemDef]:
	var known := save_data.meta_progression.found_item_ids.duplicate()
	for recipe in game_content.smithing_recipes:
		known.append(recipe.output_item_id)
	for recipe in game_content.jewelcrafting_recipes:
		known.append(recipe.output_item_id)
	# Den Starter-Stab hat jeder von Anfang an.
	if game_content.staff_config != null:
		known.append(game_content.staff_config.starter_staff_item_id)
	var hidden: Array[GridEquipmentItemDef] = []
	for item in game_content.items:
		if item is GridEquipmentItemDef and not known.has(item.id):
			hidden.append(item as GridEquipmentItemDef)
	return hidden
