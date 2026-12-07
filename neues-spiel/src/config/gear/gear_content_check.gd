class_name GearContentCheck
extends RefCounted
## Was die Ausrüstungs-Beute nur zusammen mit dem übrigen Inhalt prüfen kann (PRD Item-Affixe 4):
## die Affixe selbst, ob die Teile und Stäbe einer `GearDropConfig` existieren und von der
## richtigen Art sind, ob die Stückzahl-Affixe einer Quelle solche sind, und ob bei jeder Quelle
## neben jedem Grundwert zwei Affixe bleiben. Ohne `GameContent.gear_affixes` und ohne Quellen ist
## nichts zu prüfen (kleiner Test-Inhalt). Aus `GameContent.validate()` aufgerufen.


static func find_problems(content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	if content.gear_affixes != null:
		for problem in content.gear_affixes.validate():
			problems.append("gear_affixes: %s" % problem)
		_append(problems, "gear_affixes", _find_starter_problems(content))
	if content.dungeon != null:
		for dungeon_def in content.dungeon.dungeons:
			if dungeon_def == null or dungeon_def.loot == null or dungeon_def.loot.gear == null:
				continue
			var prefix := 'Dungeon "%s": gear' % dungeon_def.id
			_append(problems, prefix, _find_drop_problems(dungeon_def.loot.gear, content))
	for table in content.boss_loot_tables:
		if table == null or table.gear_source == null:
			continue
		var prefix := 'Boss "%s": gear_source' % table.boss_id
		var slots: Array[GridEquipmentItemDef.EquipmentSlot] = []
		for drop in table.drops:
			var equipment := content.get_item(drop.item_id) as GridEquipmentItemDef
			if equipment != null and not slots.has(equipment.equipment_slot):
				slots.append(equipment.equipment_slot)
		_append(problems, prefix, _find_source_problems(table.gear_source, slots, content))
	for item in content.items:
		var equipment := item as GridEquipmentItemDef
		if equipment != null and equipment.is_unique():
			var prefix := 'Unikat "%s"' % equipment.id
			_append(problems, prefix, _find_unique_problems(equipment, content))
	return problems


## Ein Unikat ist Rüstung oder Schmuck mit Pool, sein Boss hat eine Ausrüstungs-Quelle, es steht
## in keiner Beute-Tabelle (es fällt nur über seinen eigenen Fund, `UniqueFind`, PRD Boss-Ressourcen
## und Unikate 5.5), und es hat eine Regel des Pech-Ausgleichs mit seiner Item-ID, die über Läufe
## bleibt.
static func _find_unique_problems(
	equipment: GridEquipmentItemDef, content: GameContent
) -> Array[String]:
	var problems: Array[String] = []
	if content.gear_affixes == null or content.gear_affixes.unique == null:
		problems.append("gear_affixes.unique fehlt im GameContent.")
		return problems
	if content.gear_affixes.get_pool(equipment.equipment_slot) == null:
		problems.append("Die Item-Art hat keinen Pool (nur Rüstung und Schmuck).")
	var table := content.get_boss_loot_table(equipment.unique.boss_id)
	if table == null or table.gear_source == null:
		problems.append('Der Boss "%s" hat keine Ausrüstungs-Quelle.' % equipment.unique.boss_id)
	for loot_table in content.boss_loot_tables:
		if loot_table != null and loot_table.has_drop(equipment.id):
			problems.append('Steht in der Beute von "%s".' % loot_table.boss_id)
	var pity_rules := content.dungeon.pity_rules if content.dungeon != null else null
	var pity_rule := pity_rules.find_rule(equipment.id) if pity_rules != null else null
	if pity_rule == null:
		problems.append("Ohne Regel des Pech-Ausgleichs.")
	elif not pity_rule.persistent:
		problems.append("Die Regel des Pech-Ausgleichs muss bleiben.")
	return problems


static func _find_drop_problems(gear: GearDropConfig, content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	var slots: Array[GridEquipmentItemDef.EquipmentSlot] = []
	for piece in gear.pieces:
		if piece == null:
			continue
		var equipment := content.get_item(piece.item_id) as GridEquipmentItemDef
		if equipment == null:
			problems.append('"%s" ist kein Ausrüstungsteil.' % piece.item_id)
		elif not GearAffixConfig.GEAR_SLOTS.has(equipment.equipment_slot):
			problems.append('"%s" ist weder Rüstung noch Schmuck.' % piece.item_id)
		elif not slots.has(equipment.equipment_slot):
			slots.append(equipment.equipment_slot)
	for staff in gear.staffs:
		if staff != null and not content.get_item(staff.item_id) is StaffItemDef:
			problems.append('"%s" ist kein Stab.' % staff.item_id)
	if gear.source != null:
		problems.append_array(_find_source_problems(gear.source, slots, content))
	return problems


## Die Stückzahl-Affixe der Quelle gibt es, und jede ihrer Item-Arten behält genug Affixe.
static func _find_source_problems(
	source: GearSourceDef, slots: Array[GridEquipmentItemDef.EquipmentSlot], content: GameContent
) -> Array[String]:
	var problems: Array[String] = []
	var affixes := content.gear_affixes
	if affixes == null:
		problems.append("gear_affixes fehlt im GameContent.")
		return problems
	for affix_id in source.get_count_affix_ids():
		if not affixes.get_affix(affix_id) is CountGearAffixDef:
			problems.append('"%s" ist kein Stückzahl-Affix.' % affix_id)
	for slot in slots:
		problems.append_array(affixes.find_viability_problems(slot, source.get_count_affix_ids()))
	return problems


## Jedes Start-Teil ist Rüstung oder Schmuck, und sein Grundwert steht bei den Grundwerten seiner
## Item-Art.
static func _find_starter_problems(content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	for starter in content.gear_affixes.starter_pieces:
		if starter == null:
			continue
		var equipment := content.get_item(starter.item_id) as GridEquipmentItemDef
		var pool: GearAffixPoolDef = null
		if equipment != null:
			pool = content.gear_affixes.get_pool(equipment.equipment_slot)
		if pool == null:
			problems.append('Start-Teil "%s" ist weder Rüstung noch Schmuck.' % starter.item_id)
			continue
		var has_base := false
		for entry in pool.base_values:
			has_base = has_base or entry.affix_id == starter.base_affix_id
		if not has_base:
			problems.append(
				(
					'Start-Teil "%s": "%s" ist kein Grundwert seiner Item-Art.'
					% [starter.item_id, starter.base_affix_id]
				)
			)
	return problems


static func _append(problems: Array[String], prefix: String, found: Array[String]) -> void:
	for problem in found:
		problems.append("%s: %s" % [prefix, problem])
