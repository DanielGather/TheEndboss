class_name EssenceInfoBuilder
extends RefCounted
## Die Seite „Essenzen“ im Regeln-Fenster (Regel 12, PRD Essenzen 7): die Regeln und je Stufe, wozu
## sie dient und wozu zwei werden. Texte aus der `EssenceConfig`.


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
