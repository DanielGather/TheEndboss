class_name RuneInfoBuilder
extends RefCounted
## Die Seite „Stäbe und Runen“ im Regeln-Fenster und in der Enzyklopädie (Regel 12, PRD
## Stäbe/Runen/Passivbaum 10): die Grundregeln, jeder Stab mit Runenplätzen und Eigenschaft, die
## Fertigkeits-Runen (je Zauber Verhalten im Dungeon und im Boss-Kampf, Tags, passende Runen), was
## vom Bestand mit welchem Zauber wirkt (PRD Kettenblitz/Pulsschlag 4.4 und 8), jede
## Unterstützungs-Rune mit Wirkung und Preis je Stufe, und die Begriffe.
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
	for skill_rune in catalog.skill_runes:
		sections.append(_build_skill(skill_rune, game_content, ui))
	var fit := InfoSection.create(ui.info_fit_heading, InfoSection.Category.RUNES)
	fit.with_heading_color(ui.accent_color)
	for fit_line in ui.info_fit_lines:
		fit.add(InfoLine.create(fit_line))
	sections.append(fit)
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
		"boss_conditions":
		game_content.dungeon.info_ui.boss_conditions.describe_from_tier(
			drops.boss_higher_level_from_tier
		),
		"boss_level": str(drops.boss_higher_level),
		"merge_count": str(game_content.runes.config.runes_per_merge),
		"merge_cost": RuneTexts.describe_merge_cost(game_content, ui),
	}
	for source_line in ui.info_sources_lines:
		section.add(InfoLine.create(source_line.format(placeholders)))
	_add_shop_lines(section, game_content, ui)
	for skill_rune in game_content.runes.skill_runes:
		var source_text := _describe_skill_source(skill_rune, game_content, ui)
		if not source_text.is_empty():
			section.add(InfoLine.create(source_text))
	return section


## Die Unterstützungs-Runen des Händlers in der Reihenfolge der `ShopConfig`, und die davon, die
## nur er verkauft (nicht im Beute-Pool der `RuneDropConfig`).
static func _add_shop_lines(
	section: InfoSection, game_content: GameContent, ui: RuneUiConfig
) -> void:
	if game_content.shop_config == null:
		return
	var sold: PackedStringArray = []
	var shop_only: PackedStringArray = []
	for offer in game_content.shop_config.offers:
		var rune_item := game_content.get_item(offer.item_id) as RuneItemDef
		if offer.is_consumable() or rune_item == null or rune_item.is_skill_rune():
			continue
		var rune := rune_item.support_rune
		sold.append(rune.display_name)
		if game_content.runes.drops.weights.get(rune.id, 0.0) <= 0.0:
			shop_only.append(rune.display_name)
	var separator := ui.info_name_separator
	if not sold.is_empty():
		section.add(
			InfoLine.create(ui.info_shop_runes_format.format({"names": separator.join(sold)}))
		)
	if not shop_only.is_empty():
		section.add(
			InfoLine.create(ui.info_shop_only_format.format({"names": separator.join(shop_only)}))
		)


## Woher eine Fertigkeits-Rune kommt und ob der Händler sie danach (oder von Anfang an) verkauft;
## leer ohne Quelle und ohne Ware.
static func _describe_skill_source(
	skill_rune: SkillRuneDef, game_content: GameContent, ui: RuneUiConfig
) -> String:
	var reach_text := _describe_skill_reach(skill_rune, game_content, ui)
	var price := _find_offer_price(RuneItemDef.skill_item_id(skill_rune.id), game_content)
	if price <= 0:
		return reach_text
	if reach_text.is_empty():
		return ui.skill_rune_shop_only_format.format(
			{"name": skill_rune.display_name, "gold": str(price)}
		)
	return reach_text + " " + ui.skill_rune_shop_after_format.format({"gold": str(price)})


## Der Preis dieser Ware beim Händler; 0, wenn er sie nicht verkauft.
static func _find_offer_price(item_id: String, game_content: GameContent) -> int:
	if game_content.shop_config == null:
		return 0
	for offer in game_content.shop_config.offers:
		if offer.item_id == item_id:
			return offer.price
	return 0


## Wodurch eine Fertigkeits-Rune sicher kommt (Boss-Sieg oder Dungeon-Abschluss); leer ohne Quelle.
static func _describe_skill_reach(
	skill_rune: SkillRuneDef, game_content: GameContent, ui: RuneUiConfig
) -> String:
	var encounter := game_content.get_boss_encounter(skill_rune.first_victory_boss_id)
	if encounter != null:
		return ui.skill_rune_source_format.format(
			{"name": skill_rune.display_name, "boss": encounter.display_name}
		)
	if skill_rune.first_clear_dungeon_id.is_empty() or game_content.dungeon == null:
		return ""
	var dungeon := game_content.dungeon.get_dungeon(skill_rune.first_clear_dungeon_id)
	if dungeon == null:
		return ""
	return (
		ui
		. skill_rune_dungeon_source_format
		. format(
			{
				"name": skill_rune.display_name,
				"dungeon": dungeon.display_name,
				"tier": str(skill_rune.first_clear_dungeon_tier),
			}
		)
	)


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


## Eine Fertigkeits-Rune unter ihrem Namen in ihrer Akzentfarbe: was sie tut, wie im Dungeon und im
## Boss-Kampf (Zahlen aus der Config des Zaubers), ihre Tags und die passenden Unterstützungs-Runen
## (dieselbe Prüfung wie im Stab).
static func _build_skill(
	skill_rune: SkillRuneDef, game_content: GameContent, ui: RuneUiConfig
) -> InfoSection:
	var section := InfoSection.create(skill_rune.display_name, InfoSection.Category.RUNES)
	section.with_heading_color(skill_rune.accent_color)
	section.add(InfoLine.create(ui.info_skill_kind_text).with_swatch(skill_rune.accent_color))
	section.add(InfoLine.create(skill_rune.description))
	var placeholders := _skill_placeholders(skill_rune, game_content)
	var dungeon_text := skill_rune.dungeon_text.format(placeholders)
	section.add(InfoLine.create(ui.info_skill_dungeon_format.format({"text": dungeon_text})))
	var boss_text := skill_rune.boss_text.format(placeholders)
	section.add(InfoLine.create(ui.info_skill_boss_format.format({"text": boss_text})))
	var tags: int = game_content.dungeon.abilities.get_ability_tags().get(skill_rune.ability_id, 0)
	section.add(InfoLine.create(ui.info_skill_tags_format.format({"tags": ui.describe_tags(tags)})))
	var fitting: PackedStringArray = []
	for rune in game_content.runes.support_runes:
		if RuneTexts.fits_skill(rune, skill_rune, game_content):
			fitting.append(rune.display_name)
	var fitting_text := ui.info_skill_fitting_format.format(
		{"count": str(fitting.size()), "names": ui.info_name_separator.join(fitting)}
	)
	section.add(InfoLine.create(fitting_text))
	return section


## Die Zahlen für die Texte der Fertigkeits-Runen aus den Configs der Zauber.
static func _skill_placeholders(skill_rune: SkillRuneDef, game_content: GameContent) -> Dictionary:
	var abilities := game_content.dungeon.abilities
	var spell := abilities.get_start_spell_def(skill_rune.ability_id)
	var chain := abilities.chain_lightning
	var pulse := abilities.pulse
	var lance := abilities.frost_lance
	var beam := abilities.ember_beam
	var spirits := abilities.ember_spirits
	var mine := abilities.rune_mine
	return {
		"cooldown": RuneTexts.format_number(spell.base_cooldown_ms / 1000.0),
		"damage_percent": str(roundi(spell.base_damage_factor * RuneTexts.PERCENT)),
		"range": str(roundi(spell.base_range_px)),
		"jumps": str(chain.jump_count),
		"jump_radius": str(roundi(chain.jump_radius_px)),
		"jump_percent": RuneTexts.format_number(chain.jump_damage_percent),
		"repeat_percent": RuneTexts.format_number(chain.repeat_damage_percent),
		"aim_width": str(roundi(chain.aim_width_px)),
		"radius": str(roundi(pulse.base_radius_px)),
		"edge_percent": RuneTexts.format_number(pulse.edge_damage_percent),
		"speed": str(roundi(lance.projectile_speed_px)),
		"pierce": str(lance.pierce_count),
		"chill_factor": RuneTexts.format_number(lance.chill_factor),
		"shatter_percent": RuneTexts.format_number(lance.shatter_damage_percent),
		"shatter_radius": str(roundi(lance.shatter_radius_px)),
		"tick": str(roundi(beam.base_cooldown_ms)),
		"heat_step": RuneTexts.format_number(beam.heat_step_ms / 1000.0),
		"heat_percent": RuneTexts.format_number(beam.heat_step_percent),
		"heat_max": RuneTexts.format_number(beam.heat_max_percent),
		"slow_percent": RuneTexts.format_number(beam.move_slow_percent),
		"beam_length": str(roundi(beam.arena_range_px)),
		"spirits": str(spirits.spirit_count),
		"lifetime": RuneTexts.format_number(spirits.lifetime_ms / 1000.0),
		"reform": RuneTexts.format_number(spirits.reform_ms / 1000.0),
		"arena_range": str(roundi(spirits.arena_range_px)),
		"command_percent": RuneTexts.format_number(spirits.command_damage_bonus_percent),
		"max_mines": str(mine.max_mines),
		"arm": RuneTexts.format_number(mine.arm_ms / 1000.0),
		"mine_radius": str(roundi(mine.explosion_radius_px)),
		"throw_range": str(roundi(mine.base_range_px)),
		"fuse": RuneTexts.format_number(mine.arena_fuse_ms / 1000.0),
	}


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
	var rune_config := game_content.runes.config
	for level in range(1, rune_config.max_effective_level + 1):
		# Über der Grenze des Verschmelzens nur als wirkende Stufe (PRD Barriere/Schwarzglut/Verderben
		# 6.3): durch Überladen, Lehrmeister und Zusatzboni.
		var template := (
			ui.level_line_format
			if level <= rune_config.max_level
			else ui.effective_level_line_format
		)
		section.add(
			InfoLine.create(
				template.format(
					{"level": str(level), "text": RuneTexts.describe_level(rune, level, ui)}
				)
			)
		)
	return section
