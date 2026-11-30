class_name StaffStarter
extends RefCounted
## Jeder Spielstand hat einen Stab mit Fertigkeits-Rune (PRD Stäbe/Runen/Passivbaum 6): ein neuer
## Charakter und einer aus Schema 26. Besitzt der Spieler keinen Stab, bekommt er den Starter-Stab
## ins aktive Raster, sonst ins Lager; passt er nirgends hin, versucht es das nächste Laden wieder.
## Besitzt er keine Fertigkeits-Rune, steckt die Starter-Rune im Stab. Reine Funktion (Regel 5).

const INSTANCE_ID_FORMAT: String = "starter-staff-%d"


## Der Spielstand mit Starter-Stab und Starter-Rune, falls sie fehlen; sonst derselbe.
static func ensure(save_data: SaveData, game_content: GameContent) -> SaveData:
	var config := game_content.staff_config
	if config == null or game_content.runes == null:
		return save_data
	return _with_skill_rune(_with_starter_staff(save_data, game_content), game_content)


## Besitzt der Spieler keinen Stab, bekommt er den Starter-Stab.
static func _with_starter_staff(save_data: SaveData, game_content: GameContent) -> SaveData:
	var config := game_content.staff_config
	var holdings := save_data.holdings
	if StaffRules.count_owned_staffs(holdings, game_content) > 0:
		return save_data
	if not game_content.get_item(config.starter_staff_item_id) is StaffItemDef:
		return save_data
	var holdings_after := _with_staff(
		holdings, config.starter_staff_item_id, _free_instance_id(holdings), game_content
	)
	if holdings_after == null:
		return save_data
	return save_data.with_holdings(holdings_after)


## Besitzt der Spieler keine Fertigkeits-Rune (weder in einem Stab noch im Lager), steckt die
## Starter-Rune im Stab des aktiven Rasters, sonst im ersten Stab mit freiem Platz dafür.
static func _with_skill_rune(save_data: SaveData, game_content: GameContent) -> SaveData:
	var starter_rune_id := game_content.staff_config.starter_skill_rune_id
	var staff_runes := save_data.meta_progression.staff_runes
	if game_content.runes.get_skill_rune(starter_rune_id) == null:
		return save_data
	if RuneSocketing.count_owned_skill_runes(save_data.holdings, staff_runes, game_content) > 0:
		return save_data
	var staff_entries: Array[GridItemEntry] = []
	var active_staff := StaffRules.find_active_staff_entry(save_data.holdings, game_content)
	if active_staff != null:
		staff_entries.append(active_staff)
	for grid_entry in save_data.holdings.get_all_entries():
		if game_content.get_item(grid_entry.item_id) is StaffItemDef:
			staff_entries.append(grid_entry)
	if staff_entries.is_empty():
		return save_data
	var instance_id := staff_entries[0].instance_id
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(
			staff_runes.with_set(
				instance_id, staff_runes.get_set(instance_id).with_skill(starter_rune_id)
			)
		)
	)


## Der Besitz mit dem Stab im aktiven Raster, sonst im Lager; `null`, wenn er nirgends passt.
static func _with_staff(
	holdings: ItemHoldings, item_id: String, instance_id: String, game_content: GameContent
) -> ItemHoldings:
	var shapes := game_content.get_item_shapes_by_item_id()
	for container_id: String in [ContainerIds.ACTIVE, ContainerIds.STORAGE]:
		var container_def := holdings.get_container_def(container_id, game_content)
		var addition := InventoryGrid.add_item_to_grid(
			holdings.get_container_entries(container_id),
			container_def.size,
			shapes,
			item_id,
			instance_id,
			container_def.frames_as_outline
		)
		if addition.is_ok:
			return holdings.with_container_entries(container_id, (addition as GridAddition).entries)
	return null


static func _free_instance_id(holdings: ItemHoldings) -> String:
	var number := 0
	while holdings.has_instance(INSTANCE_ID_FORMAT % number):
		number += 1
	return INSTANCE_ID_FORMAT % number
