class_name BossLootInfoBuilder
extends RefCounted
## Die Beute-Seite im „i“ der Boss-Auswahl (Wunsch von Daniel vom 20.11.2026: man soll vor dem
## Kampf wissen, was dort droppen kann; Regel 12). Alles aus den Configs dieser Stufe: die
## Item-Auswahl nach dem Sieg (`BossLootTable`: wie viele Teile, mit der Stufe mehr und in besserer
## Qualität, mit welchen Tiers sie würfeln), je Teil ein Abschnitt mit dem, was es würfeln kann
## (Grundwerte und Affixe seiner Item-Art, PRD Item-Affixe 4.2 bis 4.5), und das Material
## (`material_loot`: was immer kommt, was mit welcher Chance). Ein Boss ohne Items (Seelenhirte)
## zeigt nur das Material. Die Texte stehen in der `DungeonInfoUiConfig`. Dazu das Unikat des
## Bosses (PRD Boss-Ressourcen und Unikate 5.5) mit Chance, Pech-Ausgleich und Zähler; seine Texte
## stehen in der `UniqueConfig`.


## Hängt die Beute dieses Bosses an `info` an (Seite `BOSS_LOOT`); `tier` ist 1 + Zahl der
## Bedingungen (höchstens die letzte Stufe). `loot_pity`:
## die Zähler des Pech-Ausgleichs aus dem Spielstand (für die Unikate; leer = 0).
static func add_sections(
	info: DungeonInfoData,
	encounter: BossEncounterConfig,
	tier: int,
	content: GameContent,
	loot_pity: Dictionary[String, int] = {}
) -> void:
	var texts := content.dungeon.info_ui
	var loot_table := content.get_boss_loot_table(encounter.boss_id)
	if loot_table != null and not _get_droppable_items(loot_table, content).is_empty():
		for section in _build_items(loot_table, encounter, tier, content, texts):
			info.add_section(section)
	for equipment in UniqueFind.list_for_boss(encounter.boss_id, content):
		info.add_section(_build_unique(equipment, tier, content, loot_pity))
	if encounter.material_loot != null:
		info.add_section(_build_material(encounter.material_loot, tier, content, texts))
	if content.runes != null and content.runes.drops != null and content.runes.ui != null:
		info.add_section(_build_rune(content.runes, tier))
	if content.runes != null and content.runes.words != null:
		info.add_section(_build_tablet(content.runes.words.tablet, encounter.boss_id, content))


## Ein Unikat des Bosses: Effekt (mit Symbol), Preis, Chance und Stufe, der Pech-Ausgleich und
## der Zähler (Einzahl bei genau einem Sieg).
static func _build_unique(
	equipment: GridEquipmentItemDef,
	tier: int,
	content: GameContent,
	loot_pity: Dictionary[String, int]
) -> InfoSection:
	var config := content.gear_affixes.unique
	var unique := equipment.unique
	var section := InfoSection.create(
		config.info_heading_format.format({"name": equipment.display_name}),
		InfoSection.Category.BOSS_LOOT
	)
	section.with_heading_color(config.rarity_color)
	section.add(
		InfoLine.create(config.effect_line_format.format({"effect": unique.description})).with_icon(
			equipment.icon_ref
		)
	)
	section.add(
		(
			InfoLine
			. create(
				config.drawback_line_format.format({"drawback": unique.drawback_text}),
				InfoLine.Tone.WORSE
			)
			. with_color(config.drawback_info_color)
		)
	)
	if tier < unique.source_tier:
		section.add(InfoLine.create(config.info_other_tier_text))
	var conditions := content.dungeon.info_ui.boss_conditions.describe_from_tier(unique.source_tier)
	var percent := UpgradeStrengthTexts.format_number(unique.drop_chance * 100.0)
	section.add(
		InfoLine.create(
			config.info_chance_format.format({"conditions": conditions, "percent": percent})
		)
	)
	var pity_rule := content.dungeon.pity_rules.find_rule(equipment.id)
	if pity_rule == null:
		return section
	var guaranteed := str(pity_rule.guarantee_after + 1)
	section.add(InfoLine.create(config.info_guarantee_format.format({"count": guaranteed})))
	var misses: int = loot_pity.get(equipment.id, 0)
	var counter_format := (
		config.info_counter_one_format if misses == 1 else config.info_counter_format
	)
	section.add(
		InfoLine.create(counter_format.format({"count": str(misses), "conditions": conditions}))
	)
	return section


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


## Wie viele Teile zur Wahl stehen, in welcher Qualität und mit welchen Tiers, dann je Teil ein
## Abschnitt mit seinem Namen und dem, was es auf dieser Stufe würfeln kann; das Symbol steht vor
## der ersten Zeile.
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
	var source := loot_table.gear_source if content.gear_affixes != null else null
	if source != null:
		var factor := content.gear_affixes.better_tier_weight_factor
		offer.add(InfoLine.create(_describe_boss_tiers(source.get_window(tier), factor, texts)))
	var sections: Array[InfoSection] = [offer]
	for item in _get_droppable_items(loot_table, content):
		if item is StaffItemDef and content.staff_config != null:
			sections.append(_build_staff(item as StaffItemDef, quality, content.staff_config))
		elif source != null:
			sections.append(_build_item(item, source, tier, content.gear_affixes, texts))
	return sections


## Mit welchen Tiers und Chancen jeder Platz eines Teils dieses Bosses würfelt; `default_factor` für
## ein Fenster ohne eigene Gewichte.
static func _describe_boss_tiers(
	window: GearTierWindowDef, default_factor: float, texts: DungeonInfoUiConfig
) -> String:
	var values := _get_window_values(window, default_factor, texts)
	if window.worst_tier == window.best_tier:
		return texts.boss_conditions.loot_single_tier_format.format(values)
	return texts.boss_conditions.loot_tiers_format.format(values)


## Dasselbe für eine Dungeon-Stufe (`GearDropInfoBuilder`).
static func describe_tiers(
	window: GearTierWindowDef, default_factor: float, texts: DungeonInfoUiConfig
) -> String:
	var values := _get_window_values(window, default_factor, texts)
	if window.worst_tier == window.best_tier:
		return texts.boss_loot_single_tier_format.format(values)
	return texts.boss_loot_tiers_format.format(values)


static func _get_window_values(
	window: GearTierWindowDef, default_factor: float, texts: DungeonInfoUiConfig
) -> Dictionary[String, String]:
	var values: Dictionary[String, String] = {
		"count": str(GearAffixConfig.AFFIXES_PER_PIECE),
		"chances": GearDropInfoBuilder.describe_chances(window, default_factor, texts),
		"tier": str(window.best_tier),
	}
	return values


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


## Was ein Rüstungs- oder Schmuckstück würfeln kann: die Grundwerte und die Affixe seiner Item-Art
## (ein Stückzahl-Affix nur, wenn ihn dieser Boss auf dieser Stufe gibt). Ohne Pool für die Item-Art
## bleibt der Abschnitt leer.
static func _build_item(
	item: GridEquipmentItemDef,
	source: GearSourceDef,
	tier: int,
	affixes: GearAffixConfig,
	texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(item.display_name, InfoSection.Category.BOSS_LOOT)
	var pool := affixes.get_pool(item.equipment_slot)
	if pool == null:
		return section
	var base_names: PackedStringArray = []
	for entry in pool.base_values:
		base_names.append(affixes.get_affix(entry.affix_id).display_name)
	var affix_names: PackedStringArray = []
	for entry in pool.affixes:
		var affix := affixes.get_affix(entry.affix_id)
		if affix is CountGearAffixDef and not source.allows_count_affix(entry.affix_id, tier):
			continue
		affix_names.append(affix.display_name)
	var separator := texts.boss_loot_name_separator
	section.add(
		(
			InfoLine
			. create(
				texts.boss_loot_base_values_format.format({"names": separator.join(base_names)})
			)
			. with_icon(item.icon_ref)
		)
	)
	(
		section
		. add(
			(
				InfoLine
				. create(
					(
						texts
						. boss_loot_affixes_format
						. format(
							{
								"count": str(GearAffixConfig.AFFIXES_PER_PIECE),
								"names": separator.join(affix_names),
							}
						)
					)
				)
			)
		)
	)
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
## ihrer ID da. Eine Boss-Ressource sagt dazu, für welchen Schritt der Schmiede sie ist.
static func _item_line(
	item_id: String, line_format: String, values: Dictionary[String, String], content: GameContent
) -> InfoLine:
	var item := content.get_item(item_id)
	var all_values: Dictionary[String, String] = values.duplicate()
	all_values["item"] = item.display_name if item != null else item_id
	var line := InfoLine.create(_add_resource_use(line_format.format(all_values), item_id, content))
	if item != null:
		line.with_icon(item.icon_ref)
	return line


## Die Zeile mit dem Schritt der Werkbank, den diese Boss-Ressource bezahlt; sonst unverändert.
static func _add_resource_use(line_text: String, item_id: String, content: GameContent) -> String:
	var reforge := content.reforge_config
	var info_ui := content.dungeon.info_ui
	if reforge == null or info_ui == null or info_ui.reforge_info == null:
		return line_text
	var resources := ReforgeInfoBuilder.get_boss_resources(reforge)
	for action_id in resources:
		var action := reforge.get_action(action_id)
		if resources[action_id] == item_id and action != null:
			return info_ui.reforge_info.boss_resource_use_format.format(
				{"line": line_text, "step": action.display_name}
			)
	return line_text


static func _describe_quantity(entry: LootEntryDef, texts: DungeonInfoUiConfig) -> String:
	if entry.quantity_min == entry.quantity_max:
		return texts.quantity_single_format.format({"count": str(entry.quantity_min)})
	return texts.quantity_range_format.format(
		{"min": str(entry.quantity_min), "max": str(entry.quantity_max)}
	)
