class_name TreasureGoblinInfoBuilder
extends RefCounted
## Der Schatz-Goblin im Regeln-Fenster des Dungeons (Regel 12, PRD_Beute_Fortschrittskette 4.3 und
## 7), auf der Seite „Beute“: wie oft er kommt (Chance je Lauf aus den Prüfungen bis kurz vor dem
## geplanten Ende, dazu der Pech-Ausgleich), was er tut, die Spritzer und was er erlegt bringt. Nur
## in einem Dungeon mit Jackpot und nur, wenn er an ist. Texte aus der `DungeonInfoUiConfig`, Zahlen
## aus den Configs.


static func build(
	game_content: GameContent, dungeon: DungeonDef, texts: DungeonInfoUiConfig
) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var config := game_content.dungeon.treasure_goblin
	if config == null or not config.enabled:
		return sections
	if dungeon.loot == null or dungeon.loot.treasure_goblin_table == null:
		return sections
	var section := InfoSection.create(texts.goblin_heading, InfoSection.Category.DROPS)
	section.add(InfoLine.create(_describe_chance(config, dungeon, game_content, texts)))
	var goblin := config.goblin
	var seconds := UpgradeStrengthTexts.format_number(goblin.lifetime_s)
	section.add(InfoLine.create(texts.goblin_behavior_format.format({"seconds": seconds})))
	var spill_percent := UpgradeStrengthTexts.format_number(goblin.spill_every_hp_fraction * 100.0)
	section.add(InfoLine.create(texts.goblin_spill_format.format({"percent": spill_percent})))
	section.add(InfoLine.create(texts.goblin_jackpot_text))
	var jackpot := dungeon.loot.treasure_goblin_table
	for entry in jackpot.guaranteed:
		section.add(_entry_line(entry, texts.boss_material_guaranteed_format, game_content, texts))
	for entry in jackpot.independent:
		section.add(_entry_line(entry, texts.boss_material_chance_format, game_content, texts))
	sections.append(section)
	return sections


## „In etwa 34 % der Läufe“: 1 − (1 − Chance) hoch die Zahl der Prüfungen eines Laufs (von der
## ersten bis kurz vor dem geplanten Ende; ohne festes Ende in einem Fenster des Endlos-Modus).
static func _describe_chance(
	config: TreasureGoblinConfig,
	dungeon: DungeonDef,
	game_content: GameContent,
	texts: DungeonInfoUiConfig
) -> String:
	var horizon_s := dungeon.end_condition.get_planned_end_sec() - config.no_spawn_last_s
	if is_inf(horizon_s):
		horizon_s = config.endless_window_s
	var check_count := maxi(
		0, floori((horizon_s - config.first_check_s) / config.check_interval_s) + 1
	)
	var chance := 1.0 - pow(1.0 - config.spawn_chance, check_count)
	var tier_text := ""
	if config.min_tier > 1:
		tier_text = texts.goblin_tier_format.format({"tier": str(config.min_tier)})
	var rule := game_content.dungeon.pity_rules.find_rule(config.pity_key)
	return (
		texts
		. goblin_chance_format
		. format(
			{
				"percent": UpgradeStrengthTexts.format_number(roundf(chance * 100.0)),
				"tier": tier_text,
				"pity": str(rule.guarantee_after) if rule != null else "?",
			}
		)
	)


static func _entry_line(
	entry: LootEntryDef, line_format: String, game_content: GameContent, texts: DungeonInfoUiConfig
) -> InfoLine:
	var item := game_content.get_item(entry.item_id)
	var quantity := texts.quantity_single_format.format({"count": str(entry.quantity_min)})
	if entry.quantity_max != entry.quantity_min:
		quantity = texts.quantity_range_format.format(
			{"min": str(entry.quantity_min), "max": str(entry.quantity_max)}
		)
	var line := (
		InfoLine
		. create(
			(
				line_format
				. format(
					{
						"item": item.display_name if item != null else entry.item_id,
						"quantity": quantity,
						"percent": UpgradeStrengthTexts.format_number(entry.drop_chance_percent),
					}
				)
			)
		)
	)
	if item != null:
		line.with_icon(item.icon_ref)
	return line
