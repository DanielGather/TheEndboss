class_name EssenceInfoBuilder
extends RefCounted
## Die Seite „Essenzen“ im Regeln-Fenster (Regel 12, PRD Essenzen 7): die Regeln und je Stufe, wozu
## sie dient, ihr Tier-Fenster beim Neu würfeln (PRD Item-Umschmieden 4.2) und wozu zwei werden.
## Texte aus der `EssenceConfig`.


static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var config := game_content.essence_config
	if config == null:
		return sections

	var rules := InfoSection.create(config.info_heading, InfoSection.Category.ESSENCES)
	for rule_line in config.info_rules_lines:
		rules.add(InfoLine.create(rule_line))
	sections.append(rules)

	for essence in config.essences:
		var tier_section := InfoSection.create(
			game_content.get_display_name(essence.item_id), InfoSection.Category.ESSENCES
		)
		tier_section.add(InfoLine.create(config.info_use_text))
		if game_content.dungeon != null and game_content.dungeon.info_ui != null:
			var tiers := GearDropInfoBuilder.describe_tiers(
				essence.reforge_worst_tier, essence.reforge_best_tier, game_content.dungeon.info_ui
			)
			tier_section.add(InfoLine.create(config.info_window_format.format({"tiers": tiers})))
		if not essence.next_item_id.is_empty():
			tier_section.add(
				InfoLine.create(
					config.info_next_format.format(
						{"next": game_content.get_display_name(essence.next_item_id)}
					)
				)
			)
		sections.append(tier_section)

	return sections
