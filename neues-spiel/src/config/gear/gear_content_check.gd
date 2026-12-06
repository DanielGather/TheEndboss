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


static func _append(problems: Array[String], prefix: String, found: Array[String]) -> void:
	for problem in found:
		problems.append("%s: %s" % [prefix, problem])
