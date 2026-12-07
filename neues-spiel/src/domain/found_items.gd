class_name FoundItems
extends RefCounted
## Welche Beutestücke der Spieler schon gefunden hat (Daniel, 25.11.2026): Die Enzyklopädie verrät
## sie erst, wenn man sie einmal hatte. Herstellbare Ausrüstung zählt nicht dazu, ihre Rezepte sind
## offen. Dasselbe gilt für Unterstützungs-Runen (PRD Stäbe/Runen/Passivbaum 10) und die Zusatzboni
## verderbter Runen (PRD Barriere/Schwarzglut/Verderben 7). Reine Funktionen (Regel 5).

## Beginn der Einträge in `found_item_ids` für Zusatzboni (`corruption_bonus_<id>`).
const CORRUPTION_BONUS_PREFIX: String = "corruption_bonus_"
## Beginn der Einträge in `found_item_ids` für Unikate (`unique_<item_id>`, PRD Boss-Ressourcen und
## Unikate 7): Die Enzyklopädie zeigt ein Unikat als „???“, bis man es einmal hatte.
const UNIQUE_PREFIX: String = "unique_"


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
		var equipment := rune_item as GridEquipmentItemDef
		if equipment != null and equipment.is_unique() and not found.has(unique_key(entry.item_id)):
			found.append(unique_key(entry.item_id))
	# Ein gefundenes Unikat, das im vollen Lager noch wartet, ist auch gefunden (Etappe 7).
	for waiting in save_data.meta_progression.gear.pending:
		var waiting_item := game_content.get_item(waiting.item_id) as GridEquipmentItemDef
		var waiting_key := unique_key(waiting.item_id)
		if waiting_item != null and waiting_item.is_unique() and not found.has(waiting_key):
			found.append(waiting_key)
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


## Der Eintrag in `found_item_ids` für ein Unikat.
static func unique_key(item_id: String) -> String:
	return UNIQUE_PREFIX + item_id


## Die Namen der Unikate, die der Spieler noch nie hatte (für die Enzyklopädie, Etappe 8).
static func get_hidden_unique_names(
	save_data: SaveData, game_content: GameContent
) -> Array[String]:
	var names: Array[String] = []
	var found := save_data.meta_progression.found_item_ids
	for item in game_content.items:
		var equipment := item as GridEquipmentItemDef
		if equipment != null and equipment.is_unique() and not found.has(unique_key(item.id)):
			names.append(item.display_name)
	return names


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


## Die noch nie gefundenen Beutestücke: Ausrüstung, die ein Boss anbietet und die der Spieler noch
## nie hatte. Alles andere ist kein Geheimnis (Rahmen aus Rezepten, der Starter-Stab, gewöhnliche
## Dungeon-Ausrüstung, PRD Item-Affixe 4.6).
static func get_hidden_items(
	save_data: SaveData, game_content: GameContent
) -> Array[GridEquipmentItemDef]:
	var found := save_data.meta_progression.found_item_ids
	var boss_item_ids: Dictionary[String, bool] = {}
	for table in game_content.boss_loot_tables:
		if table == null:
			continue
		for drop in table.drops:
			boss_item_ids[drop.item_id] = true
	var hidden: Array[GridEquipmentItemDef] = []
	for item in game_content.items:
		if item is GridEquipmentItemDef and boss_item_ids.has(item.id) and not found.has(item.id):
			hidden.append(item as GridEquipmentItemDef)
	return hidden
