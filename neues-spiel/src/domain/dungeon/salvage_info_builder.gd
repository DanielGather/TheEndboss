class_name SalvageInfoBuilder
extends RefCounted
## Die Seite „Einschmelzen“ im Regeln-Fenster (Regel 12, PRD Einschmelzen 5): die Regeln mit den
## Anteilen aus der `SalvageConfig` und welche Essenz jede Qualität bringt. Texte aus der
## `SalvageConfig`, Namen der Qualitäten aus der `QualityConfig`.


static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var config := game_content.salvage_config
	if config == null:
		return sections

	var rules := InfoSection.create(config.info_heading, InfoSection.Category.SALVAGE)
	var shares := {
		"ingots": roundi(config.ingot_refund_share * 100.0),
		"xp": roundi(config.xp_refund_share * 100.0),
	}
	for rule_line in config.info_rules_lines:
		rules.add(InfoLine.create(rule_line.format(shares)))
	sections.append(rules)

	var essences := InfoSection.create(config.info_essence_heading, InfoSection.Category.SALVAGE)
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		var tier_def := game_content.quality_config.get_tier_def(tier)
		var essence_id := config.get_essence_item_id(tier)
		var essence_line := (
			config
			. info_essence_format
			. format(
				{
					"quality":
					ItemQuality.get_key_name(tier) if tier_def == null else tier_def.display_name,
					"essence": game_content.get_display_name(essence_id),
				}
			)
		)
		essences.add(InfoLine.create(essence_line))
	sections.append(essences)
	return sections
