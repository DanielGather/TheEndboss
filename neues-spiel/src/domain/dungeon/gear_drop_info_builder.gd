class_name GearDropInfoBuilder
extends RefCounted
## Die Ausrüstung eines Dungeons im Regeln-Fenster (PRD Item-Affixe 7, Seite „Beute“): welche Teile
## und Stäbe hier fallen, wie oft, mit welchen Tiers auf dieser Stufe, die Tier-Fenster aller Stufen
## (das der gewählten hervorgehoben) und die Stückzahl-Affixe, die hier möglich sind. Wie die Seite
## „Beute“ im „i“ der Boss-Auswahl (`BossLootInfoBuilder`). Nur in einem Dungeon mit
## `DungeonLootConfig.gear`. Texte aus der `DungeonInfoUiConfig`, Zahlen aus den Configs.


static func build(
	game_content: GameContent, dungeon: DungeonDef, tier: int, texts: DungeonInfoUiConfig
) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	if dungeon.loot == null or dungeon.loot.gear == null or game_content.gear_affixes == null:
		return sections
	var gear := dungeon.loot.gear
	var section := InfoSection.create(texts.gear_drop_heading, InfoSection.Category.DROPS)
	section.add(InfoLine.create(_describe_chances(gear, texts)))
	section.add(InfoLine.create(_describe_chests(gear, texts)))
	var factor := game_content.gear_affixes.better_tier_weight_factor
	section.add(
		InfoLine.create(
			BossLootInfoBuilder.describe_tiers(gear.source.get_window(tier), factor, texts)
		)
	)
	section.add(InfoLine.create(_describe_pieces(gear, game_content, texts)))
	var staffs := _describe_staffs(gear, tier, game_content, texts)
	if not staffs.is_empty():
		section.add(InfoLine.create(staffs))
	var counts := _describe_count_affixes(gear.source, tier, game_content.gear_affixes, texts)
	if not counts.is_empty():
		section.add(InfoLine.create(counts))
	section.add(InfoLine.create(texts.gear_drop_windows_heading))
	for window_index in gear.source.windows.size():
		var window := gear.source.windows[window_index]
		var is_current := gear.source.get_window(tier) == window
		section.add(
			InfoLine.create(
				describe_window(gear.source, window_index, factor, texts),
				InfoLine.Tone.BETTER if is_current else InfoLine.Tone.NORMAL
			)
		)
	sections.append(section)
	return sections


static func _describe_chances(gear: GearDropConfig, texts: DungeonInfoUiConfig) -> String:
	return (
		texts
		. gear_drop_chances_format
		. format(
			{
				"normal": UpgradeStrengthTexts.format_number(gear.normal_chance_percent),
				"elite": UpgradeStrengthTexts.format_number(gear.elite_chance_percent),
			}
		)
	)


static func _describe_chests(gear: GearDropConfig, texts: DungeonInfoUiConfig) -> String:
	return (
		texts
		. gear_drop_chests_format
		. format(
			{
				"bronze": UpgradeStrengthTexts.format_number(gear.bronze_chest_chance_percent),
				"bronze_count": str(gear.bronze_chest_count),
				"silver": str(gear.silver_chest_count),
				"gold": str(gear.gold_chest_count),
				"goblin": str(gear.goblin_count),
			}
		)
	)


static func _describe_pieces(
	gear: GearDropConfig, game_content: GameContent, texts: DungeonInfoUiConfig
) -> String:
	var names := PackedStringArray()
	for piece in gear.pieces:
		names.append(_item_name(piece.item_id, game_content))
	return texts.gear_drop_pieces_format.format(
		{"names": texts.boss_loot_name_separator.join(names)}
	)


## Die Stäbe, die auf dieser Stufe fallen können, mit ihrem Anteil an den Funden; leer ohne Stab.
static func _describe_staffs(
	gear: GearDropConfig, tier: int, game_content: GameContent, texts: DungeonInfoUiConfig
) -> String:
	var names := PackedStringArray()
	for staff in gear.get_staffs_for_tier(tier):
		names.append(_item_name(staff.item_id, game_content))
	if names.is_empty():
		return ""
	var template := CountText.pick(
		names.size(), texts.gear_drop_one_staff_format, texts.gear_drop_staffs_format
	)
	return (
		template
		. format(
			{
				"percent": UpgradeStrengthTexts.format_number(gear.staff_share_percent),
				"names": texts.boss_loot_name_separator.join(names),
			}
		)
	)


## Die Stückzahl-Affixe, die auf dieser Stufe fallen können; leer, wenn keiner.
static func _describe_count_affixes(
	source: GearSourceDef, tier: int, affixes: GearAffixConfig, texts: DungeonInfoUiConfig
) -> String:
	var names := PackedStringArray()
	for affix_id in source.get_count_affix_ids():
		var affix := affixes.get_affix(affix_id)
		if affix != null and source.allows_count_affix(affix_id, tier):
			names.append(affix.display_name)
	if names.is_empty():
		return ""
	return texts.gear_drop_count_affixes_format.format(
		{"names": texts.boss_loot_name_separator.join(names)}
	)


## „Stufe 3–5: T6 50 % · T5 33 % · T4 17 %“, beim letzten Fenster „ab Stufe 10: …“ (auch für die
## Seite „Ausrüstung und Affixe“, `GearInfoBuilder`). `default_factor` gilt für Fenster ohne eigene
## Gewichte (`GearAffixConfig.better_tier_weight_factor`).
static func describe_window(
	source: GearSourceDef,
	window_index: int,
	default_factor: float,
	texts: DungeonInfoUiConfig,
	is_boss: bool = false
) -> String:
	var window := source.windows[window_index]
	var tiers := describe_chances(window, default_factor, texts)
	if is_boss:
		return _describe_boss_window(source, window_index, tiers, texts.boss_conditions)
	if window_index == source.windows.size() - 1:
		return texts.gear_drop_window_open_format.format(
			{"from": str(window.from_tier), "tiers": tiers}
		)
	var last_tier := source.windows[window_index + 1].from_tier - 1
	if last_tier == window.from_tier:
		return texts.gear_drop_window_one_stage_format.format(
			{"from": str(window.from_tier), "tiers": tiers}
		)
	return texts.gear_drop_window_format.format(
		{"from": str(window.from_tier), "to": str(last_tier), "tiers": tiers}
	)


## Dasselbe bei einem Boss, mit Bedingungen statt Stufen.
static func _describe_boss_window(
	source: GearSourceDef, window_index: int, tiers: String, texts: BossConditionTextConfig
) -> String:
	var from_tier := source.windows[window_index].from_tier
	var conditions := texts.describe_from_tier(from_tier)
	if window_index < source.windows.size() - 1:
		conditions = texts.describe_tier_range(
			from_tier, source.windows[window_index + 1].from_tier - 1
		)
	return texts.window_format.format({"conditions": conditions, "tiers": tiers})


## Die Chance je Tier eines Fensters vom schlechtesten zum besten („T6 57 % · T5 29 % · T4 14 %“)
## nach `GearTierWindowDef.get_tier_weights`, bei einem einzigen Tier nur „T6“.
static func describe_chances(
	window: GearTierWindowDef, default_factor: float, texts: DungeonInfoUiConfig
) -> String:
	if window.worst_tier == window.best_tier:
		return texts.gear_drop_window_single_tier_format.format({"tier": str(window.best_tier)})
	var weights := window.get_tier_weights(default_factor)
	var total := 0.0
	for weight in weights:
		total += weight
	var parts := PackedStringArray()
	for weight_index in weights.size():
		var values := {
			"tier": str(window.worst_tier - weight_index),
			"percent": str(roundi(weights[weight_index] / total * 100.0)),
		}
		parts.append(texts.gear_drop_window_tier_chance_format.format(values))
	return texts.gear_drop_window_chance_separator.join(parts)


## „T6 bis T5“ oder bei einem einzigen Tier „T6“ (auch für die Fenster der Essenzen auf der Seite
## „Schmiede“, `ReforgeInfoBuilder`).
static func describe_tiers(worst_tier: int, best_tier: int, texts: DungeonInfoUiConfig) -> String:
	if worst_tier == best_tier:
		return texts.gear_drop_window_single_tier_format.format({"tier": str(best_tier)})
	return texts.gear_drop_window_tiers_format.format(
		{"worst": str(worst_tier), "best": str(best_tier)}
	)


static func _item_name(item_id: String, game_content: GameContent) -> String:
	var item := game_content.get_item(item_id)
	return item.display_name if item != null else item_id
