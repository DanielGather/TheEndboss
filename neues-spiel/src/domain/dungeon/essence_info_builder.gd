class_name EssenceInfoBuilder
extends RefCounted
## Die Seite „Essenzen“ im Regeln-Fenster (Regel 12, PRD Essenzen 7): die Regeln, je Stufe ihre
## Wirkung in der Schmiede (Qualität, Veredelung, Extra-Sockel) und wozu zwei werden, dazu die
## Begriffe „Veredelt“ und „Extra-Sockel“. Texte aus der `EssenceConfig`.


static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var config := game_content.essence_config
	if config == null:
		return sections

	var rules := InfoSection.create(config.info_heading, InfoSection.Category.ESSENCES)
	var max_sockets := (
		game_content.socket_config.max_sockets if game_content.socket_config != null else 0
	)
	for rule_line in config.info_rules_lines:
		rules.add(InfoLine.create(rule_line.format({"max_sockets": max_sockets})))
	sections.append(rules)

	for essence in config.essences:
		var tier_section := InfoSection.create(
			game_content.get_display_name(essence.item_id), InfoSection.Category.ESSENCES
		)
		for line_text in _quality_lines(essence, config, game_content):
			tier_section.add(InfoLine.create(line_text))
		for line_text in EssenceEffectText.build_lines(essence, config):
			tier_section.add(InfoLine.create(line_text))
		if not essence.next_item_id.is_empty():
			tier_section.add(
				InfoLine.create(
					config.info_next_format.format(
						{"next": game_content.get_display_name(essence.next_item_id)}
					)
				)
			)
		sections.append(tier_section)

	var terms := InfoSection.create(config.info_terms_heading, InfoSection.Category.ESSENCES)
	terms.add(_term(config.term_refined_text, config.term_refined_tooltip))
	terms.add(_term(config.term_extra_sockets_text, config.term_extra_sockets_tooltip))
	sections.append(terms)
	return sections


static func _quality_lines(
	essence: EssenceDef, config: EssenceConfig, game_content: GameContent
) -> Array[String]:
	var lines: Array[String] = []
	var bonuses := essence.get_quality_bonuses()
	for tier in bonuses:
		if bonuses[tier] <= 0.0:
			continue
		var tier_def := game_content.quality_config.get_tier_def(tier)
		(
			lines
			. append(
				(
					config
					. info_quality_format
					. format(
						{
							"percent": EssenceEffectText.format_percent(bonuses[tier]),
							"quality":
							(
								ItemQuality.get_key_name(tier)
								if tier_def == null
								else tier_def.display_name
							),
						}
					)
				)
			)
		)
	return lines


static func _term(text: String, tooltip: String) -> InfoLine:
	var line := InfoLine.create(text)
	line.tooltip = tooltip
	return line
