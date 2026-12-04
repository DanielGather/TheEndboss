class_name FoundItems
extends RefCounted
## Welche Beutestücke der Spieler schon gefunden hat (Daniel, 25.11.2026): Die Enzyklopädie verrät
## sie erst, wenn man sie einmal hatte. Herstellbare Ausrüstung zählt nicht dazu, ihre Rezepte sind
## offen. Dasselbe gilt für Unterstützungs-Runen (PRD Stäbe/Runen/Passivbaum 10). Reine Funktionen
## (Regel 5).


## Derselbe Stand, dazu jedes Beutestück gemerkt, das gerade in einem Container liegt; ohne Neues
## derselbe Stand.
static func record(save_data: SaveData, game_content: GameContent) -> SaveData:
	var hidden_ids := PackedStringArray()
	for item in get_hidden_items(save_data, game_content):
		hidden_ids.append(item.id)
	var found := save_data.meta_progression.found_item_ids.duplicate()
	for entry in save_data.get_all_grid_entries():
		var is_new_rune := game_content.get_item(entry.item_id) is RuneItemDef
		if (hidden_ids.has(entry.item_id) or is_new_rune) and not found.has(entry.item_id):
			found.append(entry.item_id)
	if found.size() == save_data.meta_progression.found_item_ids.size():
		return save_data
	return save_data.with_meta_progression(save_data.meta_progression.with_found_items(found))


## Die Namen der noch nie gefundenen Beutestücke (zum Verdecken, `InfoMask`).
static func get_hidden_names(save_data: SaveData, game_content: GameContent) -> Array[String]:
	var names: Array[String] = []
	for item in get_hidden_items(save_data, game_content):
		names.append(item.display_name)
	names.append_array(get_hidden_rune_names(save_data, game_content))
	return names


## Die Namen der Runen, von denen der Spieler noch keine hatte (Unterstützungs-Runen auf keiner
## Stufe). Eine Rune zählt als gefunden, sobald sie einmal im Besitz lag oder in einem Stab steckt.
## Fertigkeits-Runen ohne Boss als Quelle (der Feuerball liegt jedem Spielstand bei) sind nie
## verdeckt.
static func get_hidden_rune_names(save_data: SaveData, game_content: GameContent) -> Array[String]:
	var names: Array[String] = []
	if game_content.runes == null:
		return names
	var found := save_data.meta_progression.found_item_ids
	var socketed: Dictionary[StringName, bool] = {}
	var staff_runes := save_data.meta_progression.staff_runes
	for instance_id in staff_runes.sets:
		socketed[staff_runes.sets[instance_id].skill_rune_id] = true
		for slot_index in staff_runes.sets[instance_id].supports:
			socketed[staff_runes.sets[instance_id].supports[slot_index].rune_id] = true
	for rune in game_content.runes.support_runes:
		var is_found := socketed.has(rune.id)
		for level in range(1, game_content.runes.config.max_level + 1):
			is_found = is_found or found.has(RuneItemDef.support_item_id(rune.id, level))
		if not is_found:
			names.append(rune.display_name)
	for skill_rune in game_content.runes.skill_runes:
		if skill_rune.first_victory_boss_id.is_empty() or socketed.has(skill_rune.id):
			continue
		if not found.has(RuneItemDef.skill_item_id(skill_rune.id)):
			names.append(skill_rune.display_name)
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
