class_name LadderInfoBuilder
extends RefCounted
## Die Seite „Stärke und Stufen“ des Regeln-Fensters (PRD Balancing-Leiter, Regel 12): was die
## Spielerstärke ist, die Stufen jedes Dungeons mit ihrem Beute-Zuschlag; für die Enzyklopädie auch
## alle Bosse mit Zielstärke und Bedingungen. Alles aus den Configs. Reine Funktion (Regel 5).


## Die Abschnitte der Seite.
static func build(content: GameContent, texts: DungeonInfoUiConfig) -> Array[InfoSection]:
	var category := InfoSection.Category.LADDER
	var power := InfoSection.create(texts.ladder_power_heading, category)
	power.add(InfoLine.create(texts.ladder_power_text))

	var dungeons := InfoSection.create(texts.ladder_dungeon_heading, category)
	for dungeon in content.dungeon.get_dungeons_sorted():
		dungeons.add(InfoLine.create(_describe_dungeon(dungeon, texts)))
	var resistance_text := ElementInfoBuilder.describe_tiers(
		content.dungeon.scaling, content.element_config
	)
	if not resistance_text.is_empty():
		dungeons.add(InfoLine.create(resistance_text))

	return [power, dungeons] as Array[InfoSection]


## Alle Bosse mit der Zielstärke ihrer Grundform und den Namen ihrer Bedingungen (Kapitel „Bosse“
## der Enzyklopädie).
static func build_bosses(content: GameContent, texts: DungeonInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(
		texts.ladder_all_bosses_heading, InfoSection.Category.BOSS_CONDITIONS
	)
	for encounter in content.boss_encounters:
		if encounter.tiers == null:
			continue
		var condition_names := PackedStringArray()
		for condition_id in encounter.tiers.condition_ids:
			condition_names.append(content.boss_affixes.get_affix(condition_id).display_name)
		var values := {
			"boss": encounter.display_name,
			"target":
			GermanNumberFormat.format_whole_number(roundf(encounter.tiers.base_recommended_power)),
			"names": ", ".join(condition_names),
		}
		section.add(InfoLine.create(texts.ladder_boss_format.format(values)))
	return section


## Ein Dungeon mit der Zahl seiner Stufen, ohne höchste Stufe (`max_tier` 0) mit dem Hinweis, dass
## sie nie enden (Wunsch von Daniel vom 21.11.2026).
static func _describe_dungeon(dungeon: DungeonDef, texts: DungeonInfoUiConfig) -> String:
	if dungeon.max_tier == 0:
		return texts.describe_drop_boost(texts.ladder_dungeon_unlimited_format, dungeon)
	var tier_count := str(dungeon.max_tier - dungeon.min_tier + 1)
	return texts.describe_drop_boost(texts.ladder_dungeon_format, dungeon).format(
		{"tiers": tier_count}
	)


## Was die Zahl der Bedingungen eines Boss-Kampfs bringt, in Worten.
static func describe_reward(
	tier_def: BossTierDef, content: GameContent, texts: DungeonInfoUiConfig
) -> String:
	var rewards: Array[String] = []
	if tier_def.extra_offered_items > 0:
		var count := str(tier_def.extra_offered_items)
		rewards.append(texts.ladder_reward_cards_format.format({"count": count}))
	if tier_def.loot_quality != ItemQuality.Tier.NORMAL:
		var quality := content.quality_config.get_tier_def(tier_def.loot_quality).display_name
		rewards.append(texts.ladder_reward_quality_format.format({"quality": quality}))
	if rewards.is_empty():
		return texts.ladder_reward_none_text
	return ", ".join(rewards)
