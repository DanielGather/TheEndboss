class_name ReforgeContentCheck
extends RefCounted
## Was das Umschmieden nur zusammen mit dem übrigen Inhalt prüfen kann (PRD Item-Umschmieden 4):
## Die Barren sind Materialien, jede Herkunft mit Ausrüstung hat Barren, und die Stückzahl-Affixe
## der Essenzen sind solche. Ohne `GameContent.reforge_config` ist nichts zu prüfen (kleiner
## Test-Inhalt). Aus `GameContent.validate()` aufgerufen.


static func find_problems(content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	var config := content.reforge_config
	if config == null:
		return problems
	for problem in config.validate():
		problems.append("reforge_config: %s" % problem)
	for origin_ingot in config.origin_ingots:
		if origin_ingot == null:
			continue
		if not content.get_item(origin_ingot.ingot_item_id) is StackableItemDef:
			problems.append(
				'reforge_config: Barren "%s" ist kein Material.' % origin_ingot.ingot_item_id
			)
	var material_ids: Array[String] = [config.socket_item_id, config.quality_item_id]
	material_ids.append_array(config.get_boss_resource_ids())
	if config.corruption != null:
		material_ids.append(config.corruption.currency_item_id)
	for material_id in material_ids:
		if not content.get_item(material_id) is StackableItemDef:
			problems.append('reforge_config: "%s" ist kein Material.' % material_id)
	if (
		content.socket_config != null
		and config.socket_costs.size() != content.socket_config.max_sockets
	):
		problems.append(
			(
				"reforge_config: socket_costs braucht %d Einträge (max_sockets), hat %d."
				% [content.socket_config.max_sockets, config.socket_costs.size()]
			)
		)
	for origin_id in _find_gear_origin_ids(content):
		if config.get_ingot_item_id(origin_id).is_empty():
			problems.append('reforge_config: Die Herkunft "%s" hat keine Barren.' % origin_id)
	problems.append_array(_find_essence_problems(content))
	return problems


## Die IDs aller Dungeons und Bosse, die Ausrüstung mit Affixen geben.
static func _find_gear_origin_ids(content: GameContent) -> Array[String]:
	var origin_ids: Array[String] = []
	if content.dungeon != null:
		for dungeon_def in content.dungeon.dungeons:
			if dungeon_def == null or dungeon_def.loot == null or dungeon_def.loot.gear == null:
				continue
			if dungeon_def.loot.gear.source != null:
				origin_ids.append(dungeon_def.id)
	for table in content.boss_loot_tables:
		if table != null and table.gear_source != null:
			origin_ids.append(table.boss_id)
	return origin_ids


static func _find_essence_problems(content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	if content.essence_config == null or content.gear_affixes == null:
		return problems
	for essence in content.essence_config.essences:
		if essence == null:
			continue
		for affix_id in essence.count_affix_ids:
			if not content.gear_affixes.get_affix(affix_id) is CountGearAffixDef:
				problems.append(
					(
						'essence_config: Essenz "%s": "%s" ist kein Stückzahl-Affix.'
						% [essence.item_id, affix_id]
					)
				)
	return problems
