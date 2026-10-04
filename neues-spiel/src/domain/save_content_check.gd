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
		_check_item_upgrades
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
