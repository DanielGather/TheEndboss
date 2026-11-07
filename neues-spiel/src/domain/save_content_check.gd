class_name SaveContentCheck
extends RefCounted
## Prüft einen gelesenen Spielstand gegen den Inhalt (`GameContent`): die Prüfungen, die
## `SaveDictReader` nicht ohne Inhalt machen kann. In TheIdle prüft nur der Server einen Patch
## (`validatePatch` in save-character); hier prüft das Laden die Datei für sich allein. Die Codes
## stammen, wo die Bedeutung gleich ist, von dort.
##
## Die Prüfungen laufen in dieser Reihenfolge, die erste Ablehnung gewinnt:
##   1. Skills: Level nicht über dem Höchstlevel der `SkillConfig` (SAVE_INVALID_SKILL)
##   2. Inventar: bekannte Items (SAVE_UNKNOWN_ITEM), keine Ausrüstung
##      (SAVE_INVENTORY_CONTAINS_EQUIPMENT), keine negative Menge (SAVE_NEGATIVE_QUANTITY), je
##      Kategorie höchstens `INVENTORY_SLOT_CAP` Items mit Menge über 0
##      (SAVE_INVENTORY_CAP_EXCEEDED)
##   3. Raster: bekannte Items (SAVE_UNKNOWN_ITEM), nur Ausrüstung
##      (SAVE_GRID_CONTAINS_NON_EQUIPMENT), jedes Item hat eine gültige Form (GRID_UNKNOWN_ITEM),
##      Instanz-IDs über beide Raster eindeutig (GRID_DUPLICATE_INSTANCE)
##   4. Instanz-IDs: `crafted-N` nur mit N < equipment_crafted_count, `boss-loot-N` nur mit
##      N < boss_loot_claim_count (SAVE_INSTANCE_ID_NOT_ISSUED), sonst kollidierte der nächste Fund
##   5. Upgrades: Stufe ab 0 (SAVE_INVALID_ITEM_UPGRADES), nur für Instanzen in einem Raster
##      (SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE), höchstens so viele Stufen wie Schritte in der
##      `ItemUpgradeConfig` (SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH)
##   6. Qualität (PRD Crafting-Qualität 6): bekannte Stufe (SAVE_INVALID_ITEM_QUALITIES), nur für
##      Instanzen in einem Raster (SAVE_ITEM_QUALITY_UNKNOWN_INSTANCE), nie für Rahmen und Boss-
##      Beute (SAVE_ITEM_QUALITY_NOT_ALLOWED)
##   7. Kunstwerk-Effekte: nur für Instanzen in einem Raster (SAVE_ARTWORK_EFFECT_UNKNOWN_INSTANCE),
##      bekannte Effekt-ID im Pool (SAVE_INVALID_ARTWORK_EFFECT), nur an einem Kunstwerk
##      (SAVE_ARTWORK_EFFECT_WITHOUT_ARTWORK)
## Überlappungen und Positionen außerhalb des Rasters lehnt die Prüfung nicht ab: Das repariert
## `InventoryGrid.repair_grid_layouts` danach (die Formen können sich zwischen zwei Versionen
## ändern).


## Erfolg, wenn der Spielstand zum Inhalt passt, sonst die erste Ablehnung als `Outcome.failure()`.
static func check(save_data: SaveData, game_content: GameContent) -> Outcome:
	var checks: Array[Callable] = [
		_check_skills,
		_check_inventory,
		_check_grid_items,
		_check_instance_ids,
		_check_item_upgrades,
		_check_item_qualities,
		_check_artwork_effects
	]
	for single_check in checks:
		var outcome: Outcome = single_check.call(save_data, game_content)
		if not outcome.is_ok:
			return outcome
	return Outcome.success()


static func _check_skills(save_data: SaveData, game_content: GameContent) -> Outcome:
	for skill_type: Skills.SkillType in Skills.SkillType.values():
		var max_level := game_content.get_skill_config(skill_type).max_level
		var level := save_data.skills.get_progress(skill_type).level
		if level > max_level:
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_SKILL,
				(
					"%s.%s: Level %d liegt über dem Höchstlevel %d."
					% [SaveData.KEY_SKILLS, SaveData.get_skill_key(skill_type), level, max_level]
				)
			)
	return Outcome.success()


static func _check_inventory(save_data: SaveData, game_content: GameContent) -> Outcome:
	var distinct_count_by_category: Dictionary[InventoryCategory.Category, int] = {}
	for item_id in save_data.inventory:
		var item := game_content.get_item(item_id)
		if item == null:
			return Outcome.failure(
				ErrorCodes.SAVE_UNKNOWN_ITEM, 'inventory: unbekannte Item-ID "%s".' % item_id
			)
		if item is GridEquipmentItemDef:
			return Outcome.failure(
				ErrorCodes.SAVE_INVENTORY_CONTAINS_EQUIPMENT,
				'inventory: "%s" gehört ins Raster, nicht ins Inventar.' % item_id
			)
		var quantity := save_data.inventory[item_id]
		if quantity < 0:
			return Outcome.failure(
				ErrorCodes.SAVE_NEGATIVE_QUANTITY,
				'inventory: Menge von "%s" darf nicht negativ sein (ist %d).' % [item_id, quantity]
			)
		if quantity > 0:
			var category := InventoryCategory.category_for_item(item)
			var count_so_far: int = distinct_count_by_category.get(category, 0)
			distinct_count_by_category[category] = count_so_far + 1

	for category in distinct_count_by_category:
		if distinct_count_by_category[category] > InventoryCategory.INVENTORY_SLOT_CAP:
			return Outcome.failure(
				ErrorCodes.SAVE_INVENTORY_CAP_EXCEEDED,
				(
					"inventory: Kategorie %s hat %d verschiedene Items, erlaubt sind %d."
					% [
						InventoryCategory.Category.keys()[category],
						distinct_count_by_category[category],
						InventoryCategory.INVENTORY_SLOT_CAP
					]
				)
			)
	return Outcome.success()


static func _check_grid_items(save_data: SaveData, game_content: GameContent) -> Outcome:
	var shape_by_item_id := game_content.get_equipment_shapes_by_item_id()
	var seen_instance_ids: Dictionary[String, bool] = {}
	for grid_entry in save_data.get_all_grid_entries():
		var entry_outcome := _check_grid_entry(grid_entry, game_content, shape_by_item_id)
		if not entry_outcome.is_ok:
			return entry_outcome
		if seen_instance_ids.has(grid_entry.instance_id):
			return Outcome.failure(
				ErrorCodes.GRID_DUPLICATE_INSTANCE,
				'Die Instanz "%s" liegt mehrfach in den Rastern.' % grid_entry.instance_id
			)
		seen_instance_ids[grid_entry.instance_id] = true
	return Outcome.success()


static func _check_grid_entry(
	grid_entry: GridItemEntry,
	game_content: GameContent,
	shape_by_item_id: Dictionary[String, ItemShape]
) -> Outcome:
	var item := game_content.get_item(grid_entry.item_id)
	if item == null:
		return Outcome.failure(
			ErrorCodes.SAVE_UNKNOWN_ITEM,
			(
				'Raster: unbekannte Item-ID "%s" (Instanz "%s").'
				% [grid_entry.item_id, grid_entry.instance_id]
			)
		)
	if not item is GridEquipmentItemDef:
		return Outcome.failure(
			ErrorCodes.SAVE_GRID_CONTAINS_NON_EQUIPMENT,
			(
				'Raster: "%s" ist keine Ausrüstung (Instanz "%s").'
				% [grid_entry.item_id, grid_entry.instance_id]
			)
		)
	var item_shape: ItemShape = shape_by_item_id.get(grid_entry.item_id, null)
	if item_shape == null or item_shape.get_cells().is_empty():
		return Outcome.failure(
			ErrorCodes.GRID_UNKNOWN_ITEM,
			(
				'Raster: "%s" hat keine gültige Form (Instanz "%s").'
				% [grid_entry.item_id, grid_entry.instance_id]
			)
		)
	return Outcome.success()


static func _check_instance_ids(save_data: SaveData, _game_content: GameContent) -> Outcome:
	var issued_count_by_prefix: Dictionary[String, int] = {
		SmithingCraft.INSTANCE_ID_PREFIX: save_data.account_stats.equipment_crafted_count,
		BossLootClaim.INSTANCE_ID_PREFIX: save_data.boss_loot_claim_count,
	}
	for grid_entry in save_data.get_all_grid_entries():
		for prefix in issued_count_by_prefix:
			if not grid_entry.instance_id.begins_with(prefix):
				continue
			var number_text := grid_entry.instance_id.trim_prefix(prefix)
			if not _is_issued_number(number_text, issued_count_by_prefix[prefix]):
				return Outcome.failure(
					ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED,
					(
						'Raster: Instanz "%s" wurde nie vergeben (%s0 bis %s%d sind vergeben).'
						% [
							grid_entry.instance_id,
							prefix,
							prefix,
							issued_count_by_prefix[prefix] - 1
						]
					)
				)
	return Outcome.success()


## Ist der Text eine Zahl ohne Vorzeichen und ohne führende Nullen, die kleiner als `issued_count`
## ist? Nur so entsteht eine ID, die `crafted-<n>` bzw. `boss-loot-<n>` je vergeben hat.
static func _is_issued_number(number_text: String, issued_count: int) -> bool:
	if not number_text.is_valid_int():
		return false
	var number := number_text.to_int()
	return str(number) == number_text and number >= 0 and number < issued_count


static func _check_item_upgrades(save_data: SaveData, game_content: GameContent) -> Outcome:
	var item_id_by_instance_id: Dictionary[String, String] = {}
	for grid_entry in save_data.get_all_grid_entries():
		item_id_by_instance_id[grid_entry.instance_id] = grid_entry.item_id

	for instance_id in save_data.item_upgrades:
		var level := save_data.item_upgrades[instance_id]
		if level < 0:
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_ITEM_UPGRADES,
				(
					'item_upgrades: Stufe von "%s" muss eine ganze Zahl ab 0 sein (ist %d).'
					% [instance_id, level]
				)
			)
		if not item_id_by_instance_id.has(instance_id):
			return Outcome.failure(
				ErrorCodes.SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE,
				'item_upgrades: unbekannte Instanz "%s".' % instance_id
			)
		var item_id := item_id_by_instance_id[instance_id]
		var highest_level := game_content.item_upgrade_config.get_steps(item_id).size()
		if level > highest_level:
			return Outcome.failure(
				ErrorCodes.SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH,
				(
					'item_upgrades: "%s" (%s) hat Stufe %d, die höchste ist %d.'
					% [instance_id, item_id, level, highest_level]
				)
			)
	return Outcome.success()


static func _check_item_qualities(save_data: SaveData, game_content: GameContent) -> Outcome:
	var item_id_by_instance_id := _map_instances_to_items(save_data)
	var boss_item_ids := _collect_boss_item_ids(game_content)
	for instance_id in save_data.item_qualities:
		var tier_value := save_data.item_qualities[instance_id]
		if not ItemQuality.Tier.values().has(tier_value):
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_ITEM_QUALITIES,
				'item_qualities: "%s" hat die unbekannte Stufe %d.' % [instance_id, tier_value]
			)
		if not item_id_by_instance_id.has(instance_id):
			return Outcome.failure(
				ErrorCodes.SAVE_ITEM_QUALITY_UNKNOWN_INSTANCE,
				'item_qualities: unbekannte Instanz "%s".' % instance_id
			)
		var item_id := item_id_by_instance_id[instance_id]
		var item := game_content.get_item(item_id) as GridEquipmentItemDef
		if item.frame != null or boss_item_ids.has(item_id):
			return Outcome.failure(
				ErrorCodes.SAVE_ITEM_QUALITY_NOT_ALLOWED,
				'item_qualities: "%s" (%s) darf keine Qualität haben.' % [instance_id, item_id]
			)
	return Outcome.success()


static func _check_artwork_effects(save_data: SaveData, game_content: GameContent) -> Outcome:
	var item_id_by_instance_id := _map_instances_to_items(save_data)
	for instance_id in save_data.item_artwork_effects:
		var effect_id := save_data.item_artwork_effects[instance_id]
		if not item_id_by_instance_id.has(instance_id):
			return Outcome.failure(
				ErrorCodes.SAVE_ARTWORK_EFFECT_UNKNOWN_INSTANCE,
				'item_artwork_effects: unbekannte Instanz "%s".' % instance_id
			)
		if game_content.artwork_effect_pool.get_effect(effect_id) == null:
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_ARTWORK_EFFECT,
				(
					'item_artwork_effects: "%s" hat den unbekannten Effekt "%s".'
					% [instance_id, effect_id]
				)
			)
		var quality: int = save_data.item_qualities.get(instance_id, ItemQuality.Tier.NORMAL)
		if quality != ItemQuality.Tier.ARTWORK:
			return Outcome.failure(
				ErrorCodes.SAVE_ARTWORK_EFFECT_WITHOUT_ARTWORK,
				(
					'item_artwork_effects: "%s" ist kein Kunstwerk, hat aber einen Effekt.'
					% instance_id
				)
			)
	return Outcome.success()


static func _map_instances_to_items(save_data: SaveData) -> Dictionary[String, String]:
	var item_id_by_instance_id: Dictionary[String, String] = {}
	for grid_entry in save_data.get_all_grid_entries():
		item_id_by_instance_id[grid_entry.instance_id] = grid_entry.item_id
	return item_id_by_instance_id


## Die Item-IDs aller Boss-Beute; sie bekommt nie eine Qualität.
static func _collect_boss_item_ids(game_content: GameContent) -> Dictionary[String, bool]:
	var boss_item_ids: Dictionary[String, bool] = {}
	for loot_table in game_content.boss_loot_tables:
		for drop in loot_table.drops:
			boss_item_ids[drop.item_id] = true
	return boss_item_ids
