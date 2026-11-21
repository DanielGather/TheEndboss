class_name LadderInfoBuilder
extends RefCounted
## Die Seite „Stärke und Stufen“ des Regeln-Fensters (PRD Balancing-Leiter, Regel 12): was die
## Spielerstärke ist, die Stufen jedes Dungeons mit ihrem Beute-Zuschlag, die Stufen jedes Bosses
## mit Affixen, Belohnung und Zielstärke und alle Boss-Affixe. Alles aus den Configs. Reine Funktion
## (Regel 5).


## Die Abschnitte der Seite.
static func build(content: GameContent, texts: DungeonInfoUiConfig) -> Array[InfoSection]:
	var category := InfoSection.Category.LADDER
	var power := InfoSection.create(texts.ladder_power_heading, category)
	power.add(InfoLine.create(texts.ladder_power_text))

	var dungeons := InfoSection.create(texts.ladder_dungeon_heading, category)
	for dungeon in content.dungeon.get_dungeons_sorted():
		dungeons.add(InfoLine.create(_describe_dungeon(dungeon, texts)))

	var bosses := InfoSection.create(texts.ladder_boss_heading, category)
	bosses.add(InfoLine.create(texts.ladder_boss_text))
	for encounter in content.boss_encounters:
		if encounter.tiers == null:
			continue
		for tier in range(1, encounter.tiers.get_tier_count() + 1):
			bosses.add(InfoLine.create(_describe_boss_tier(encounter, tier, content, texts)))

	var affixes := InfoSection.create(texts.ladder_affix_heading, category)
	if content.boss_affixes != null:
		for affix in content.boss_affixes.affixes:
			var values := {
				"icon": affix.icon, "name": affix.display_name, "description": affix.description
			}
			affixes.add(InfoLine.create(texts.ladder_affix_format.format(values)))
	return [power, dungeons, bosses, affixes] as Array[InfoSection]


## Ein Dungeon mit der Zahl seiner Stufen, ohne höchste Stufe (`max_tier` 0) mit dem Hinweis, dass
## sie nie enden (Wunsch von Daniel vom 21.11.2026).
static func _describe_dungeon(dungeon: DungeonDef, texts: DungeonInfoUiConfig) -> String:
	var values := {
		"dungeon": dungeon.display_name,
		"tiers": str(dungeon.max_tier - dungeon.min_tier + 1),
		"points": _whole(dungeon.drop_chance_bonus_points_per_tier),
	}
	if dungeon.max_tier == 0:
		return texts.ladder_dungeon_unlimited_format.format(values)
	return texts.ladder_dungeon_format.format(values)


static func _describe_boss_tier(
	encounter: BossEncounterConfig, tier: int, content: GameContent, texts: DungeonInfoUiConfig
) -> String:
	var tier_def := encounter.tiers.get_tier(tier)
	var affix_names: Array[String] = []
	for affix in BossTierCalc.get_affixes(tier_def, content.boss_affixes):
		affix_names.append(affix.display_name)
	var affix_text := texts.ladder_no_affix_text
	if not affix_names.is_empty():
		affix_text = ", ".join(affix_names)
	var target := BossTierCalc.compute_recommended_power(
		encounter.tiers, tier, content.boss_affixes
	)
	var values := {
		"boss": encounter.display_name,
		"tier": str(tier),
		"affixes": affix_text,
		"reward": describe_reward(tier_def, content, texts),
		"target": _whole(target),
	}
	return texts.ladder_boss_tier_format.format(values)


## Die Belohnung einer Boss-Stufe in Worten (auch für das "i" der Boss-Auswahl).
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


static func _whole(number: float) -> String:
	return GermanNumberFormat.format_whole_number(roundf(number))
