class_name SpellBuildInfoBuilder
extends RefCounted
## Die Seite „Zauber und Karten“ im Regeln-Fenster und in der Enzyklopädie (PRD Karten, Builds und
## Entwicklungen, Etappe A8, Regel 12): die Auswahl beim Level-up mit Plätzen und Resonanz,
## erhöhter und mehr Schaden mit der Grenze, Zauberrang mit Entwicklung und Vollendung, je
## Start-Zauber seine Entwicklungen, Vollendungen und Verschmelzungen, und je Element die Formen.
## Texte aus der `BuildInfoConfig`, Zahlen aus `UpgradePoolConfig` und `UpgradeLimits`, Namen und
## Beschreibungen aus den Karten. Reine Funktion (Regel 5).


## Die Abschnitte der Seite; ohne Texte keine.
static func build(content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var dungeon := content.dungeon
	if dungeon == null or dungeon.info_ui == null or dungeon.info_ui.build_info == null:
		return sections
	var texts := dungeon.info_ui.build_info
	var pool := dungeon.upgrade_pool
	var choice_values := {
		"resonance": _format_number(pool.resonance_per_match * 100.0),
		"resonance_max": _format_number(pool.resonance_max_factor),
	}
	sections.append(_create_list(texts.choice_heading, texts.choice_lines, choice_values))
	var cap := dungeon.dungeon_config.upgrade_limits.max_more_damage_factor
	var damage_values := {"cap": _format_number(cap)}
	sections.append(_create_list(texts.damage_heading, texts.damage_lines, damage_values))
	var rank_values := {
		"evolution_rank": pool.evolution_spell_rank,
		"completion_rank": pool.completion_spell_rank,
	}
	sections.append(_create_list(texts.rank_heading, texts.rank_lines, rank_values))
	for spell_id: DungeonAbility.Id in DungeonAbility.Id.values():
		var evolutions := _build_evolutions(spell_id, dungeon, texts)
		if evolutions != null:
			sections.append(evolutions)
	# Ohne Element-Config keine Namen der Elemente, also keine Formen (wie die Seite „Elemente“).
	if content.element_config != null:
		for variant in dungeon.abilities.form_variants:
			sections.append(_build_forms(variant, content, texts))
	return sections


## Die Entwicklungen, Vollendungen und Verschmelzungen eines Start-Zaubers in der Farbe der
## Entwicklung; `null`, wenn er keine hat.
static func _build_evolutions(
	spell_id: DungeonAbility.Id, dungeon: DungeonContent, texts: BuildInfoConfig
) -> InfoSection:
	var abilities := dungeon.abilities
	var spell := abilities.get_start_spell_def(spell_id)
	if spell == null:
		return null
	var color := dungeon.upgrade_pool.get_color(UpgradeRarity.Rarity.EVOLUTION)
	var heading := texts.evolution_group_format.format({"spell": spell.display_name})
	var section := InfoSection.create(heading, InfoSection.Category.SPELL_BUILDS)
	section.with_heading_color(color)
	for option in abilities.upgrades:
		if option == null or not option.is_evolution() or not option.is_scoped_to(spell_id):
			continue
		var name_line := InfoLine.create(_describe_name(option, abilities, texts))
		section.add(name_line.with_swatch(color).with_color(color))
		section.add(InfoLine.create(option.description))
	return section if not section.lines.is_empty() else null


## Der Name, bei einer Vollendung mit ihrer Entwicklung, bei einer Verschmelzung mit dem, womit
## sie verschmilzt.
static func _describe_name(
	option: AbilityUpgradeOption, abilities: DungeonAbilitiesConfig, texts: BuildInfoConfig
) -> String:
	if option.is_completion():
		var evolution := abilities.get_upgrade(option.completes_evolution_id)
		var evolution_name := (
			evolution.label if evolution != null else option.completes_evolution_id
		)
		return texts.completion_format.format({"name": option.label, "evolution": evolution_name})
	if option.is_spell_fusion():
		var required: PackedStringArray = []
		for required_id in option.fusion_requires_ids:
			var required_option := abilities.get_upgrade(required_id)
			required.append(required_option.label if required_option != null else required_id)
		var requires := texts.level_separator.join(required)
		return texts.spell_fusion_format.format({"name": option.label, "requires": requires})
	return option.label


## Die Formen eines Elements: Name im Feuer → Name im Element, darunter die Beschreibung.
static func _build_forms(
	variant: FormElementVariantDef, content: GameContent, texts: BuildInfoConfig
) -> InfoSection:
	var element_name := content.element_config.get_element(variant.element).display_name
	var heading := texts.forms_heading_format.format({"element": element_name})
	var section := InfoSection.create(heading, InfoSection.Category.SPELL_BUILDS)
	section.add(InfoLine.create(texts.forms_intro))
	for form_text in variant.texts:
		var option := content.dungeon.abilities.get_upgrade(form_text.option_id)
		if option == null or form_text.label.is_empty():
			continue
		var line := texts.form_line_format.format({"fire": option.label, "name": form_text.label})
		section.add(InfoLine.create(line))
		section.add(InfoLine.create(form_text.description))
	return section


## Eine Zahl mit Komma statt Punkt und ohne unnötige Nachkommastellen (2 → „2“, 1,5 → „1,5“).
static func _format_number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return String.num(value, 2).replace(".", ",")


static func _create_list(heading: String, lines: Array[String], values: Dictionary) -> InfoSection:
	var section := InfoSection.create(heading, InfoSection.Category.SPELL_BUILDS)
	for line in lines:
		section.add(InfoLine.create(line.format(values)))
	return section
