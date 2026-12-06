class_name FoundItems
extends RefCounted
## Welche Beutestücke der Spieler schon gefunden hat (Daniel, 25.11.2026): Die Enzyklopädie verrät
## sie erst, wenn man sie einmal hatte. Herstellbare Ausrüstung zählt nicht dazu, ihre Rezepte sind
## offen. Dasselbe gilt für Unterstützungs-Runen (PRD Stäbe/Runen/Passivbaum 10) und die Zusatzboni
## verderbter Runen (PRD Barriere/Schwarzglut/Verderben 7). Reine Funktionen (Regel 5).

## Beginn der Einträge in `found_item_ids` für Zusatzboni (`corruption_bonus_<id>`).
const CORRUPTION_BONUS_PREFIX: String = "corruption_bonus_"


## Derselbe Stand, dazu jedes Beutestück gemerkt, das gerade in einem Container liegt; ohne Neues
## derselbe Stand.
static func record(save_data: SaveData, game_content: GameContent) -> SaveData:
	var hidden_ids := PackedStringArray()
	for item in get_hidden_items(save_data, game_content):
		hidden_ids.append(item.id)
	var found := save_data.meta_progression.found_item_ids.duplicate()
	for entry in save_data.get_all_grid_entries():
		var rune_item := game_content.get_item(entry.item_id)
		var is_new_rune := rune_item is RuneItemDef or rune_item is TriggerRuneItemDef
		if (hidden_ids.has(entry.item_id) or is_new_rune) and not found.has(entry.item_id):
			found.append(entry.item_id)
	# Zusatzboni verderbter Runen (PRD Barriere/Schwarzglut/Verderben 7): aus den Daten der Stücke,
	# damit auch eines im Stab zählt.
	var pieces := save_data.meta_progression.corrupted_runes.runes
	for instance_id in pieces:
		var bonus_key := corruption_bonus_key(pieces[instance_id].bonus_id)
		if pieces[instance_id].has_bonus() and not found.has(bonus_key):
			found.append(bonus_key)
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


## Die Namen der Runen, von denen der Spieler noch keine hatte (Unterstützungs- und Auslöser-Runen
## auf keiner Stufe). Eine Rune zählt als gefunden, sobald sie einmal im Besitz lag oder in einem
## Stab steckt.
## Fertigkeits-Runen ohne Quelle (der Feuerball liegt jedem Spielstand bei) sind nie verdeckt.
static func get_hidden_rune_names(save_data: SaveData, game_content: GameContent) -> Array[String]:
	var names: Array[String] = []
	if game_content.runes == null:
		return names
	var found := save_data.meta_progression.found_item_ids
	var socketed: Dictionary[StringName, bool] = {}
	var staff_runes := save_data.meta_progression.staff_runes
	for instance_id in staff_runes.sets:
		socketed[staff_runes.sets[instance_id].skill_rune_id] = true
		socketed[staff_runes.sets[instance_id].bound_skill_rune_id] = true
		socketed[staff_runes.sets[instance_id].trigger_rune_id] = true
		for slot_index in staff_runes.sets[instance_id].supports:
			socketed[staff_runes.sets[instance_id].supports[slot_index].rune_id] = true
	for rune in game_content.runes.support_runes:
		var is_found := socketed.has(rune.id)
		for level in range(1, game_content.runes.config.max_level + 1):
			is_found = is_found or found.has(RuneItemDef.support_item_id(rune.id, level))
		if not is_found:
			names.append(rune.display_name)
	for trigger_rune in game_content.runes.trigger_runes:
		var is_found := socketed.has(trigger_rune.id)
		for level in range(1, trigger_rune.lockout_ms_by_level.size() + 1):
			is_found = is_found or found.has(TriggerRuneItemDef.item_id_for(trigger_rune.id, level))
		if not is_found:
			names.append(trigger_rune.display_name)
	for skill_rune in game_content.runes.skill_runes:
		if not skill_rune.has_source() or socketed.has(skill_rune.id):
			continue
		if not found.has(RuneItemDef.skill_item_id(skill_rune.id)):
			names.append(skill_rune.display_name)
	return names


## Der Eintrag in `found_item_ids` für einen Zusatzbonus verderbter Runen.
static func corruption_bonus_key(bonus_id: StringName) -> String:
	return CORRUPTION_BONUS_PREFIX + String(bonus_id)


## Die Namen der Zusatzboni, die der Spieler noch auf keiner verderbten Rune hatte. Die Enzyklopädie
## schließt ihre Abschnitte (`InfoMask`, geschlossene Überschriften); ihre Namen bleiben in den
## Regeln lesbar.
static func get_hidden_corruption_bonus_names(
	save_data: SaveData, game_content: GameContent
) -> Array[String]:
	var names: Array[String] = []
	if game_content.runes == null or game_content.runes.corruption == null:
		return names
	var found := save_data.meta_progression.found_item_ids
	for bonus in game_content.runes.corruption.bonuses:
		if bonus != null and not found.has(corruption_bonus_key(bonus.id)):
			names.append(bonus.display_name)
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
	# Gewöhnliche Dungeon-Ausrüstung ist kein Geheimnis (PRD Item-Affixe 4.6).
	if game_content.dungeon != null:
		for dungeon_def in game_content.dungeon.dungeons:
			if dungeon_def != null and dungeon_def.loot != null and dungeon_def.loot.gear != null:
				known.append_array(dungeon_def.loot.gear.get_item_ids())
	var hidden: Array[GridEquipmentItemDef] = []
	for item in game_content.items:
		if item is GridEquipmentItemDef and not known.has(item.id):
			hidden.append(item as GridEquipmentItemDef)
	return hidden
