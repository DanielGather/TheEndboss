class_name TriggerInfoBuilder
extends RefCounted
## Die Seite „Zweitzauber und Auslöser“ im Regeln-Fenster und in der Enzyklopädie (PRD Zauber,
## Auslöser, Runenwörter 7, Etappe 12, Regel 12): die Regeln von Bindungsplatz, Auslöser und
## Sperrzeit mit den Stäben, die die Plätze haben, was ein ausgelöster Zauber je Zauber tut, jede
## Auslöser-Rune unter ihrem Namen (damit die Enzyklopädie ungefundene verdecken kann) mit Stufen
## und Preis, und die drei auslösenden Unterstützungs-Runen. Texte aus der `TriggerInfoConfig`
## (`BoundSpellConfig.info`), Zahlen aus den Configs. Reine Funktion (Regel 5).


## Die Abschnitte der Seite; leer ohne Texte.
static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var catalog := game_content.runes
	if catalog == null or catalog.bound_spell == null or catalog.bound_spell.info == null:
		return sections
	var texts := catalog.bound_spell.info
	sections.append(_build_rules(game_content, texts))
	sections.append(_build_casts(catalog.bound_spell, texts))
	var intro := _create(texts.trigger_heading, texts.accent_color)
	var trigger_values := {
		"merge_count": str(catalog.config.runes_per_merge),
		"max_level": str(catalog.config.max_level),
	}
	for line in texts.trigger_intro_lines:
		intro.add(InfoLine.create(line.format(trigger_values)))
	sections.append(intro)
	for rune in catalog.trigger_runes:
		sections.append(_build_trigger_rune(rune, game_content, texts))
	sections.append(_build_support(catalog, texts))
	return sections


static func _build_rules(game_content: GameContent, texts: TriggerInfoConfig) -> InfoSection:
	var section := _create(texts.rules_heading, texts.accent_color)
	var staffs := PackedStringArray()
	for item in game_content.items:
		var staff := item as StaffItemDef
		if staff != null and staff.has_bound_spell_slots:
			staffs.append(staff.display_name)
	var values := {
		"staffs": ", ".join(staffs),
		"percent": RuneTexts.format_number(game_content.runes.bound_spell.triggered_damage_percent),
	}
	for line in texts.rules_lines:
		section.add(InfoLine.create(line.format(values)))
	return section


static func _build_casts(config: BoundSpellConfig, texts: TriggerInfoConfig) -> InfoSection:
	var section := _create(texts.cast_heading, texts.accent_color)
	var values := {
		"beam_s": RuneTexts.format_number(config.beam_duration_ms / 1000.0),
		"spirit_s": RuneTexts.format_number(config.spirit_lifetime_ms / 1000.0),
		"max_spirits": str(config.max_extra_spirits),
	}
	for line in texts.cast_lines:
		section.add(InfoLine.create(line.format(values)))
	return section


## Eine Auslöser-Rune: was sie tut, jede Stufe und ihr Preis beim Händler.
static func _build_trigger_rune(
	rune: TriggerRuneDef, game_content: GameContent, texts: TriggerInfoConfig
) -> InfoSection:
	var section := InfoSection.create(rune.display_name, InfoSection.Category.TRIGGERS)
	section.with_heading_color(rune.accent_color)
	section.add(InfoLine.create(rune.description))
	for level in range(1, game_content.runes.config.max_level + 1):
		section.add(
			InfoLine.create(
				texts.trigger_level_format.format(
					{"level": str(level), "text": rune.describe_level(level)}
				)
			)
		)
	var price := _find_offer_price(TriggerRuneItemDef.item_id_for(rune.id, 1), game_content)
	if price > 0:
		section.add(InfoLine.create(texts.trigger_source_format.format({"gold": str(price)})))
	return section


static func _build_support(catalog: RuneCatalog, texts: TriggerInfoConfig) -> InfoSection:
	var section := _create(texts.support_heading, texts.accent_color)
	for line in texts.support_intro_lines:
		section.add(InfoLine.create(line))
	for rune_id in texts.support_rune_ids:
		var rune := catalog.get_support_rune(rune_id)
		if rune == null:
			continue
		section.add(
			InfoLine.create(
				texts.support_line_format.format(
					{"name": rune.display_name, "description": rune.description}
				)
			)
		)
	for line in texts.support_note_lines:
		section.add(InfoLine.create(line))
	return section


static func _create(heading: String, color: Color) -> InfoSection:
	return InfoSection.create(heading, InfoSection.Category.TRIGGERS).with_heading_color(color)


## Der Preis dieser Ware beim Händler; 0, wenn er sie nicht verkauft.
static func _find_offer_price(item_id: String, game_content: GameContent) -> int:
	if game_content.shop_config == null:
		return 0
	for offer in game_content.shop_config.offers:
		if offer.item_id == item_id:
			return offer.price
	return 0
