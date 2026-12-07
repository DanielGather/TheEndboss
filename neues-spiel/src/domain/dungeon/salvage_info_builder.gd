class_name SalvageInfoBuilder
extends RefCounted
## Die Seite „Einschmelzen“ im Regeln-Fenster (Regel 12, PRD Einschmelzen 5): die Regeln mit den
## Anteilen aus der `SalvageConfig` und welche Essenz ein Stück nach dem besten Tier seiner Werte
## bringt. Texte aus der `SalvageConfig`.


static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var config := game_content.salvage_config
	if config == null:
		return sections

	var rules := InfoSection.create(config.info_heading, InfoSection.Category.SALVAGE)
	var shares := {"ingots": roundi(config.ingot_refund_share * 100.0)}
	for rule_line in config.info_rules_lines:
		rules.add(InfoLine.create(rule_line.format(shares)))
	sections.append(rules)

	var essences := InfoSection.create(config.info_essence_heading, InfoSection.Category.SALVAGE)
	for tier_index in config.essence_by_best_tier.size():
		var essence_name := game_content.get_display_name(config.essence_by_best_tier[tier_index])
		essences.add(
			InfoLine.create(
				config.info_essence_format.format(
					{"tier": str(tier_index + 1), "essence": essence_name}
				)
			)
		)
	var staff_essence := game_content.get_display_name(config.essence_without_affixes_item_id)
	essences.add(
		InfoLine.create(
			config.info_essence_without_affixes_format.format({"essence": staff_essence})
		)
	)
	sections.append(essences)
	return sections
