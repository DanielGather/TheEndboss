class_name BossLootInfoBuilder
extends RefCounted
## Die Beute-Seite im Regeln-Fenster jedes Bosses (Wunsch von Daniel vom 20.11.2026: man soll
## wissen, was dort droppen kann; Regel 12). Zwei Abschnitte, beide aus den Configs dieser Stufe:
## die Item-Auswahl nach dem Sieg (`BossLootTable`: wie viele Teile, mit der Stufe mehr und in
## besserer Qualität, und welche Teile vorkommen können) und das Material (`material_loot`: was
## immer kommt, was mit welcher Chance). Ein Boss ohne Items (Seelenhirte) zeigt nur das Material.
## Die Texte stehen in der `DungeonInfoUiConfig`; die Arena hängt die Seite an die Regeln des
## Bosses.


## Hängt die Beute dieses Bosses auf dieser Stufe an `info` an (Seite `BOSS_LOOT`).
static func add_sections(
	info: DungeonInfoData, encounter: BossEncounterConfig, tier: int, content: GameContent
) -> void:
	var texts := content.dungeon.info_ui
	var loot_table := content.get_boss_loot_table(encounter.boss_id)
	if loot_table != null and _has_droppable_items(loot_table):
		info.add_section(_build_items(loot_table, encounter, tier, content, texts))
	if encounter.material_loot != null:
		info.add_section(_build_material(encounter.material_loot, tier, content, texts))


static func _has_droppable_items(loot_table: BossLootTable) -> bool:
	for drop in loot_table.drops:
		if drop != null and drop.drop_chance > 0.0:
			return true
	return false


## Wie viele Teile zur Wahl stehen und in welcher Qualität, dann je Teil eine Zeile mit Symbol. Ein
## Teil mit Chance 0 fällt nie und fehlt.
static func _build_items(
	loot_table: BossLootTable,
	encounter: BossEncounterConfig,
	tier: int,
	content: GameContent,
	texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.boss_loot_heading, InfoSection.Category.BOSS_LOOT)
	var tier_def := encounter.tiers.get_tier(tier) if encounter.tiers != null else null
	var count := loot_table.offered_item_count
	if tier_def != null:
		count += tier_def.extra_offered_items
	section.add(InfoLine.create(texts.boss_loot_offer_format.format({"count": str(count)})))
	if tier_def != null and tier_def.loot_quality != ItemQuality.Tier.NORMAL:
		var quality := content.quality_config.get_tier_def(tier_def.loot_quality).display_name
		section.add(InfoLine.create(texts.boss_loot_quality_format.format({"quality": quality})))
	for drop in loot_table.drops:
		if drop == null or drop.drop_chance <= 0.0:
			continue
		var no_values: Dictionary[String, String] = {}
		section.add(_item_line(drop.item_id, texts.boss_loot_item_format, no_values, content))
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
