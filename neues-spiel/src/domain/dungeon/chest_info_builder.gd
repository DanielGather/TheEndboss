class_name ChestInfoBuilder
extends RefCounted
## Die Truhen im Regeln-Fenster des Dungeons (Regel 12, PRD_Beute_Fortschrittskette 4.3 und 8), auf
## der Seite „Beute“: ein Abschnitt mit den Regeln (Chance der Elites, Grenze je Lauf, hinlaufen,
## Stufen-Chancen dieser Dungeon-Stufe, Pech-Ausgleich für Gold) und je Stufe ein Abschnitt mit dem
## Inhalt. Nur in einem Dungeon mit Truhen-Tabellen und nur, wenn Truhen an sind. Texte aus der
## `DungeonInfoUiConfig`, Zahlen aus den Configs.


static func build(
	game_content: GameContent, dungeon: DungeonDef, tier: int, texts: DungeonInfoUiConfig
) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var config := game_content.dungeon.chests
	if not has_chests(config, dungeon):
		return sections
	sections.append(_build_rules(game_content, config, tier, texts))
	var headings: Array[String] = [
		texts.chest_bronze_heading, texts.chest_silver_heading, texts.chest_gold_heading
	]
	for chest_tier: ChestTier.Tier in ChestTier.Tier.values():
		var section := InfoSection.create(headings[chest_tier], InfoSection.Category.DROPS)
		for table in dungeon.loot.get_chest_tables(chest_tier):
			_add_table(section, table, game_content, texts)
		_add_relic_line(section, chest_tier, config.relics, game_content)
		_add_gold_line(section, chest_tier, config.gold)
		if chest_tier == ChestTier.Tier.GOLD:
			_add_tablet_line(section, game_content)
		sections.append(section)
	return sections


## „Kann Relikte enthalten“ (PRD_Sockel_Praegen 9): die Chance der Stufe, bei Gold mit den Pools.
static func _add_relic_line(
	section: InfoSection, tier: ChestTier.Tier, drops: RelicDropConfig, game_content: GameContent
) -> void:
	if drops == null or drops.get_chance(tier) <= 0.0:
		return
	var visual := game_content.relics.visual
	var gold_share := drops.gold_pool_share if tier == ChestTier.Tier.GOLD else 0.0
	var values := {
		"percent": UpgradeStrengthTexts.format_number(drops.get_chance(tier) * 100.0),
		"rare": UpgradeStrengthTexts.format_number((1.0 - gold_share) * 100.0),
		"gold": UpgradeStrengthTexts.format_number(gold_share * 100.0),
	}
	var line_format := (
		visual.info_chest_gold_format if gold_share > 0.0 else visual.info_chest_format
	)
	section.add(InfoLine.create(line_format.format(values)))


## „Mit 5 % liegen 100 Gold dabei.“ (PRD Gold 3.1).
static func _add_gold_line(
	section: InfoSection, tier: ChestTier.Tier, gold: ChestGoldConfig
) -> void:
	if gold == null or gold.get_chance(tier) <= 0.0:
		return
	var values := {
		"percent": UpgradeStrengthTexts.format_number(gold.get_chance(tier) * 100.0),
		"gold": gold.gold_ui.format_gold(gold.gold_amount),
	}
	section.add(InfoLine.create(gold.info_format.format(values)))


## „Mit 5 % liegt eine Runentafel dabei …“ (PRD Zauber, Auslöser, Runenwörter 6.2): nur Gold-Truhen.
static func _add_tablet_line(section: InfoSection, game_content: GameContent) -> void:
	var words := game_content.runes.words if game_content.runes != null else null
	if words == null or words.tablet == null or words.tablet.gold_chest_chance <= 0.0:
		return
	var tablet := words.tablet
	var values := {
		"percent": UpgradeStrengthTexts.format_number(tablet.gold_chest_chance * 100.0),
		"name": game_content.get_display_name(tablet.item_id),
	}
	section.add(InfoLine.create(tablet.info_chest_format.format(values)))


## Fallen in diesem Dungeon Truhen?
static func has_chests(config: ChestConfig, dungeon: DungeonDef) -> bool:
	return config != null and config.enabled and dungeon.loot != null and dungeon.loot.has_chests()


static func _build_rules(
	game_content: GameContent, config: ChestConfig, tier: int, texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.chest_heading, InfoSection.Category.DROPS)
	var drop_percent := UpgradeStrengthTexts.format_number(config.elite_chest_chance * 100.0)
	section.add(
		InfoLine.create(
			texts.chest_drop_format.format(
				{"percent": drop_percent, "max": str(config.max_elite_chests_per_run)}
			)
		)
	)
	section.add(InfoLine.create(texts.chest_collect_text))
	var weights := ChestRoller.get_tier_weights(config, tier)
	var total := weights[0] + weights[1] + weights[2]
	var shares: Array[String] = []
	for weight in weights:
		shares.append(UpgradeStrengthTexts.format_number(roundf(weight / total * 1000.0) / 10.0))
	section.add(
		InfoLine.create(
			texts.chest_tiers_format.format(
				{"tier": str(tier), "bronze": shares[0], "silver": shares[1], "gold": shares[2]}
			)
		)
	)
	var rule := game_content.dungeon.pity_rules.find_rule(config.pity_key)
	if rule != null:
		var pity_format := CountText.pick(
			rule.guarantee_after, texts.chest_gold_pity_one_format, texts.chest_gold_pity_format
		)
		section.add(InfoLine.create(pity_format.format({"count": str(rule.guarantee_after)})))
	return section


## Die Einträge einer Tabelle: erst die sicheren, dann die Auswahl („Dazu 1 aus:“), dann die mit
## Chance.
static func _add_table(
	section: InfoSection, table: LootTableDef, game_content: GameContent, texts: DungeonInfoUiConfig
) -> void:
	for entry in table.guaranteed:
		section.add(
			LootInfoLines.create_line(
				entry, texts.boss_material_guaranteed_format, game_content, texts
			)
		)
	if table.pick_count > 0 and not table.weighted.is_empty():
		section.add(
			InfoLine.create(texts.chest_pick_format.format({"count": str(table.pick_count)}))
		)
		for entry in table.weighted:
			section.add(
				LootInfoLines.create_line(entry, texts.chest_choice_format, game_content, texts)
			)
	for entry in table.independent:
		section.add(
			LootInfoLines.create_line(entry, texts.chest_chance_format, game_content, texts)
		)
