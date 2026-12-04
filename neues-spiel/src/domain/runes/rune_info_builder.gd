class_name RuneInfoBuilder
extends RefCounted
## Die Seite „Stäbe und Runen“ im Regeln-Fenster und in der Enzyklopädie (Regel 12, PRD
## Stäbe/Runen/Passivbaum 10): die Grundregeln, jeder Stab mit Runenplätzen und Eigenschaft, die
## Fertigkeits-Runen, jede Unterstützungs-Rune mit Wirkung und Preis je Stufe, und die Begriffe.
## Jeder Stab und jede Rune hat einen eigenen Abschnitt unter seinem Namen, damit die Enzyklopädie
## noch nicht Gefundenes als „???“ verdecken kann. Texte aus der `RuneUiConfig`, Zahlen aus den
## Configs.


static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var catalog := game_content.runes
	if catalog == null or catalog.ui == null or game_content.staff_config == null:
		return sections
	var ui := catalog.ui
	var rules := InfoSection.create(ui.info_rules_heading, InfoSection.Category.RUNES)
	rules.with_heading_color(ui.accent_color)
	var placeholders := {
		"max_slots": str(game_content.staff_config.max_support_slots),
		"max_level": str(catalog.config.max_level),
		"merge_count": str(catalog.config.runes_per_merge),
	}
	for rule_line in ui.info_rules_lines:
		rules.add(InfoLine.create(rule_line.format(placeholders)))
	sections.append(rules)
	if catalog.drops != null:
		sections.append(_build_sources(game_content, ui))
	for item in game_content.items:
		if item is StaffItemDef:
			sections.append(_build_staff(item as StaffItemDef, game_content, ui))
	var skills := InfoSection.create(ui.info_skill_runes_heading, InfoSection.Category.RUNES)
	for skill_rune in catalog.skill_runes:
		var skill_text := ui.info_skill_line_format.format(
			{"name": skill_rune.display_name, "description": skill_rune.description}
		)
		skills.add(InfoLine.create(skill_text).with_swatch(skill_rune.accent_color))
	sections.append(skills)
	for rune in catalog.support_runes:
		sections.append(_build_rune(rune, game_content, ui))
	var terms := InfoSection.create(ui.info_terms_heading, InfoSection.Category.RUNES)
	for term in ui.info_terms:
		var term_text := ui.info_term_line_format.format(
			{"term": term, "explanation": ui.info_terms[term]}
		)
		terms.add(InfoLine.create(term_text).with_tooltip(ui.info_terms[term]))
	sections.append(terms)
	return sections


## Woher Runen kommen, mit den Zahlen aus `RuneDropConfig` und `RuneConfig`.
static func _build_sources(game_content: GameContent, ui: RuneUiConfig) -> InfoSection:
	var drops := game_content.runes.drops
	var section := InfoSection.create(ui.info_sources_heading, InfoSection.Category.RUNES)
	var placeholders := {
		"silver": str(roundi(drops.silver_chance * RuneTexts.PERCENT)),
		"gold": str(roundi(drops.gold_chance * RuneTexts.PERCENT)),
		"boss": str(roundi(drops.boss_chance * RuneTexts.PERCENT)),
		"boss_tier": str(drops.boss_higher_level_from_tier),
		"boss_level": str(drops.boss_higher_level),
		"merge_count": str(game_content.runes.config.runes_per_merge),
		"merge_cost": RuneTexts.describe_merge_cost(game_content, ui),
		"merge_xp": str(game_content.runes.config.merge_xp_reward),
	}
	for source_line in ui.info_sources_lines:
		section.add(InfoLine.create(source_line.format(placeholders)))
	for skill_rune in game_content.runes.skill_runes:
		var encounter := game_content.get_boss_encounter(skill_rune.first_victory_boss_id)
		if encounter == null:
			continue
		var source_text := ui.skill_rune_source_format.format(
			{"name": skill_rune.display_name, "boss": encounter.display_name}
		)
		section.add(InfoLine.create(source_text))
	return section


## Ein Stab: sein Angriffsschaden, seine Runenplätze und seine Eigenschaft in seiner Akzentfarbe.
static func _build_staff(
	staff: StaffItemDef, game_content: GameContent, ui: RuneUiConfig
) -> InfoSection:
	var section := InfoSection.create(staff.display_name, InfoSection.Category.RUNES)
	section.with_heading_color(staff.accent_color)
	var slots_text := StaffTexts.describe_slots(
		staff, ItemQuality.Tier.NORMAL, game_content.staff_config
	)
	section.add(InfoLine.create(slots_text).with_icon(staff.icon_ref))
	section.add(InfoLine.create(StaffTexts.describe_damage(staff, game_content.staff_config)))
	var trait_text := StaffTexts.describe_trait(staff, game_content.staff_config)
	if trait_text.is_empty():
		section.add(InfoLine.create(ui.info_no_trait_text))
	else:
		section.add(InfoLine.create(trait_text).with_color(staff.accent_color))
	return section


## Eine Unterstützungs-Rune: wozu sie passt und was sie je Stufe tut und kostet.
static func _build_rune(
	rune: SupportRuneDef, game_content: GameContent, ui: RuneUiConfig
) -> InfoSection:
	var section := InfoSection.create(rune.display_name, InfoSection.Category.RUNES)
	section.with_heading_color(rune.accent_color)
	section.add(InfoLine.create(rune.description))
	if rune.required_tags == 0:
		section.add(InfoLine.create(ui.support_kind_any_text))
	else:
		section.add(
			InfoLine.create(
				ui.support_kind_format.format({"tags": ui.describe_tags(rune.required_tags)})
			)
		)
	for level in range(1, game_content.runes.config.max_level + 1):
		section.add(
			InfoLine.create(
				ui.level_line_format.format(
					{"level": str(level), "text": RuneTexts.describe_level(rune, level, ui)}
				)
			)
		)
	return section
