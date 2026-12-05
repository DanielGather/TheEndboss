class_name BossLootInfoBuilder
extends RefCounted
## Die Beute-Seite im „i“ der Boss-Auswahl (Wunsch von Daniel vom 20.11.2026: man soll vor dem
## Kampf wissen, was dort droppen kann; Regel 12). Alles aus den Configs dieser Stufe: die
## Item-Auswahl nach dem Sieg (`BossLootTable`: wie viele Teile, mit der Stufe mehr und in besserer
## Qualität), je Teil ein Abschnitt mit seinen Werten auf dieser Stufe, und das Material
## (`material_loot`: was immer kommt, was mit welcher Chance). Ein Boss ohne Items (Seelenhirte)
## zeigt nur das Material. Die Texte stehen in der `DungeonInfoUiConfig`.


## Hängt die Beute dieses Bosses auf dieser Stufe an `info` an (Seite `BOSS_LOOT`).
static func add_sections(
	info: DungeonInfoData, encounter: BossEncounterConfig, tier: int, content: GameContent
) -> void:
	var texts := content.dungeon.info_ui
	var loot_table := content.get_boss_loot_table(encounter.boss_id)
	if loot_table != null and not _get_droppable_items(loot_table, content).is_empty():
		for section in _build_items(loot_table, encounter, tier, content, texts):
			info.add_section(section)
	if encounter.material_loot != null:
		info.add_section(_build_material(encounter.material_loot, tier, content, texts))
	if content.runes != null and content.runes.drops != null and content.runes.ui != null:
		info.add_section(_build_rune(content.runes, tier))
	if content.runes != null and content.runes.words != null:
		info.add_section(_build_tablet(content.runes.words.tablet, encounter.boss_id, content))


## Die Rune, die jeder Boss mit etwas Glück zusätzlich gibt (PRD Stäbe/Runen/Passivbaum 5.8).
static func _build_rune(catalog: RuneCatalog, tier: int) -> InfoSection:
	var section := InfoSection.create(catalog.ui.boss_rune_heading, InfoSection.Category.BOSS_LOOT)
	var rune_text := (
		catalog
		. ui
		. boss_rune_format
		. format(
			{
				"percent": str(roundi(catalog.drops.boss_chance * RuneTexts.PERCENT)),
				"level": str(catalog.drops.get_boss_level(tier)),
			}
		)
	)
	section.add(InfoLine.create(rune_text))
	return section


## Die Runentafel, die der erste Sieg über diesen Boss sicher gibt (PRD Zauber, Auslöser,
## Runenwörter 6.2); ohne Zeile, wenn er keine gibt (`add_section` lässt leere Abschnitte weg).
static func _build_tablet(
	tablet: RuneTabletConfig, boss_id: String, content: GameContent
) -> InfoSection:
	if tablet == null:
		return InfoSection.create("", InfoSection.Category.BOSS_LOOT)
	var section := InfoSection.create(tablet.info_boss_heading, InfoSection.Category.BOSS_LOOT)
	section.with_heading_color(tablet.accent_color)
	if tablet.first_victory_boss_ids.has(boss_id):
		var tablet_name := content.get_display_name(tablet.item_id)
		section.add(InfoLine.create(tablet.info_boss_format.format({"name": tablet_name})))
	return section


## Die Teile, die fallen können (Chance über 0), in der Reihenfolge der Tabelle.
static func _get_droppable_items(
	loot_table: BossLootTable, content: GameContent
) -> Array[GridEquipmentItemDef]:
	var items: Array[GridEquipmentItemDef] = []
	for drop in loot_table.drops:
		if drop == null or drop.drop_chance <= 0.0:
			continue
		var item := content.get_item(drop.item_id) as GridEquipmentItemDef
		if item != null:
			items.append(item)
	return items


## Wie viele Teile zur Wahl stehen und in welcher Qualität, dann je Teil ein Abschnitt mit seinem
## Namen und seinen Werten auf dieser Stufe (mit dem Faktor der Qualität, wie auf den Karten nach
## dem Sieg); das Symbol steht vor der ersten Zeile.
static func _build_items(
	loot_table: BossLootTable,
	encounter: BossEncounterConfig,
	tier: int,
	content: GameContent,
	texts: DungeonInfoUiConfig
) -> Array[InfoSection]:
	var offer := InfoSection.create(texts.boss_loot_heading, InfoSection.Category.BOSS_LOOT)
	var tier_def := encounter.tiers.get_tier(tier) if encounter.tiers != null else null
	var count := loot_table.offered_item_count
	var quality := ItemQuality.Tier.NORMAL
	if tier_def != null:
		count += tier_def.extra_offered_items
		quality = tier_def.loot_quality
	offer.add(InfoLine.create(texts.boss_loot_offer_format.format({"count": str(count)})))
	if quality != ItemQuality.Tier.NORMAL:
		var quality_name := content.quality_config.get_tier_def(quality).display_name
		offer.add(InfoLine.create(texts.boss_loot_quality_format.format({"quality": quality_name})))
	var sections: Array[InfoSection] = [offer]
	var factor := content.quality_config.get_stat_factor(quality)
	for item in _get_droppable_items(loot_table, content):
		if item is StaffItemDef and content.staff_config != null:
			sections.append(_build_staff(item as StaffItemDef, quality, content.staff_config))
		else:
			sections.append(_build_item(item, factor))
	return sections


## Ein Stab hat keine Werte, die mit der Qualität wachsen: Sein Abschnitt nennt die Runenplätze
## bei dieser Qualität, seinen Angriffsschaden und seine Eigenschaft.
static func _build_staff(
	staff: StaffItemDef, quality: ItemQuality.Tier, config: StaffConfig
) -> InfoSection:
	var section := InfoSection.create(staff.display_name, InfoSection.Category.BOSS_LOOT)
	section.add(
		InfoLine.create(StaffTexts.describe_slots(staff, quality, config)).with_icon(staff.icon_ref)
	)
	section.add(InfoLine.create(StaffTexts.describe_damage(staff, config)))
	var trait_text := StaffTexts.describe_trait(staff, config)
	if not trait_text.is_empty():
		section.add(InfoLine.create(trait_text))
	return section


static func _build_item(item: GridEquipmentItemDef, quality_factor: float) -> InfoSection:
	var section := InfoSection.create(item.display_name, InfoSection.Category.BOSS_LOOT)
	var stats := StatCalculator.scale_item_stats(item.stats, 0.0, null, quality_factor)
	for definition in Stats.get_definitions():
		var value := stats.get_value(definition.key)
		if value == 0.0:
			continue
		var line := InfoLine.create(Stats.format_bonus(definition, value))
		if section.lines.is_empty():
			line.with_icon(item.icon_ref)
		section.add(line)
	return section


## Was immer kommt, dann was mit Chance kommt (nur die Einträge, die auf dieser Stufe gelten).
static func _build_material(
	table: LootTableDef, tier: int, content: GameContent, texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.boss_material_heading, InfoSection.Category.BOSS_LOOT)
	for entry in table.guaranteed:
		if entry.is_active_on_tier(tier):
			var values: Dictionary[String, String] = {"quantity": _describe_quantity(entry, texts)}
			section.add(
				_item_line(entry.item_id, texts.boss_material_guaranteed_format, values, content)
			)
	for entry in table.independent:
		if entry.is_active_on_tier(tier):
			var values: Dictionary[String, String] = {
				"quantity": _describe_quantity(entry, texts),
				"percent": UpgradeStrengthTexts.format_number(entry.drop_chance_percent),
			}
			section.add(
				_item_line(entry.item_id, texts.boss_material_chance_format, values, content)
			)
	return section


## Eine Zeile mit dem Namen des Items (`{item}`) und seinem Symbol; eine unbekannte ID steht mit
## ihrer ID da.
static func _item_line(
	item_id: String, line_format: String, values: Dictionary[String, String], content: GameContent
) -> InfoLine:
	var item := content.get_item(item_id)
	var all_values: Dictionary[String, String] = values.duplicate()
	all_values["item"] = item.display_name if item != null else item_id
	var line := InfoLine.create(line_format.format(all_values))
	if item != null:
		line.with_icon(item.icon_ref)
	return line


static func _describe_quantity(entry: LootEntryDef, texts: DungeonInfoUiConfig) -> String:
	if entry.quantity_min == entry.quantity_max:
		return texts.quantity_single_format.format({"count": str(entry.quantity_min)})
	return texts.quantity_range_format.format(
		{"min": str(entry.quantity_min), "max": str(entry.quantity_max)}
	)
