class_name UniqueInfoBuilder
extends RefCounted
## Die Seite „Unikate“ im Regeln-Fenster und in der Enzyklopädie (PRD Boss-Ressourcen und Unikate 7,
## Regel 12): die Regeln für alle Unikate, der Fund, je Unikat (in der Reihenfolge der Bosse) ein
## Abschnitt mit Item-Art, Quelle, Grundwert, Qualität, Sockeln, Effekt, Preis (rot), Chance und
## Garantie, der Selbstbrand und die Begriffe mit „i“. Texte aus der `UniqueInfoConfig` an der
## `DungeonInfoUiConfig`, Zeilen für Effekt und Preis und die Farben aus der `UniqueConfig`. Die
## Enzyklopädie verdeckt den Namen eines nie gefundenen Unikats (`FoundItems`,
## `InfoMask`); das Regeln-Fenster verdeckt nichts. Reine Funktion (Regel 5).


## Die Abschnitte der Seite; ohne Texte oder ohne Unikat-Config keine.
static func build(content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var info_ui := content.dungeon.info_ui if content.dungeon != null else null
	if info_ui == null or info_ui.unique_info == null or content.gear_affixes == null:
		return sections
	var unique_config := content.gear_affixes.unique
	if unique_config == null:
		return sections
	var texts := info_ui.unique_info
	var essence := ""
	if content.salvage_config != null:
		essence = content.get_display_name(content.salvage_config.unique_essence_item_id)
	var rules := _create_list(texts.rules_heading, texts.rules_lines, {"essence": essence})
	sections.append(rules.with_heading_color(unique_config.rarity_color))
	sections.append(_create_list(texts.find_heading, texts.find_lines, {}))
	var uniques := list_uniques(content)
	for equipment in uniques:
		sections.append(_build_piece(equipment, content, texts))
	var self_burn := _build_self_burn(uniques, texts)
	if not self_burn.lines.is_empty():
		sections.append(self_burn)
	sections.append(_build_terms(info_ui, texts))
	return sections


## Alle Unikate in der Reihenfolge der Bosse (`GameContent.boss_encounters`).
static func list_uniques(content: GameContent) -> Array[GridEquipmentItemDef]:
	var uniques: Array[GridEquipmentItemDef] = []
	for encounter in content.boss_encounters:
		if encounter != null:
			uniques.append_array(UniqueFind.list_for_boss(encounter.boss_id, content))
	return uniques


## Ein Unikat: Name als Überschrift in seiner Akzentfarbe, Item-Art und Quelle, Grundwert mit
## Tier-Fenster, Mindest-Qualität, Sockel, Effekt, Preis (rot), Chance und Garantie.
static func _build_piece(
	equipment: GridEquipmentItemDef, content: GameContent, texts: UniqueInfoConfig
) -> InfoSection:
	var unique := equipment.unique
	var unique_config := content.gear_affixes.unique
	var section := InfoSection.create(equipment.display_name, InfoSection.Category.UNIQUES)
	section.with_heading_color(unique.accent_color)
	var conditions := content.dungeon.info_ui.boss_conditions.describe_from_tier(unique.source_tier)
	var boss_names := content.get_boss_names()
	var source_values := {
		"slot": GearInfoBuilder.get_slot_name(equipment.equipment_slot, content),
		"boss": boss_names.get(unique.boss_id, unique.boss_id),
		"conditions": conditions,
	}
	# Ohne Symbol: Das breite Bild des Glutträgers (3 × 1) wäre in Zeilenhöhe nur ein Strich.
	section.add(InfoLine.create(texts.piece_source_format.format(source_values)))
	var base_line := _describe_base(equipment, content, texts)
	if not base_line.is_empty():
		section.add(InfoLine.create(base_line))
	var min_quality := UniqueRoll.get_min_quality(unique, content)
	var quality_def := content.quality_config.get_tier_def(min_quality)
	if min_quality != ItemQuality.Tier.NORMAL and quality_def != null:
		section.add(
			InfoLine.create(
				texts.piece_quality_format.format({"quality": quality_def.display_name})
			)
		)
	section.add(InfoLine.create(_describe_sockets(equipment, content, texts)))
	section.add(
		InfoLine.create(unique_config.effect_line_format.format({"effect": unique.description}))
	)
	section.add(
		(
			InfoLine
			. create(
				unique_config.drawback_line_format.format({"drawback": unique.drawback_text}),
				InfoLine.Tone.WORSE
			)
			. with_color(unique_config.drawback_info_color)
		)
	)
	var chance_values := {"percent": _percent(unique.drop_chance), "conditions": conditions}
	section.add(InfoLine.create(texts.piece_chance_format.format(chance_values)))
	var pity_rule: PityRuleDef = null
	if content.dungeon.pity_rules != null:
		pity_rule = content.dungeon.pity_rules.find_rule(equipment.id)
	if pity_rule != null:
		var guarantee_values := {
			"count": str(pity_rule.guarantee_after + 1), "conditions": conditions
		}
		section.add(InfoLine.create(texts.piece_guarantee_format.format(guarantee_values)))
	return section


## „Grundwert: Leben oder Rüstung, T4 bis T3“ aus dem Pool der Item-Art und dem Tier-Fenster des
## Bosses auf der Stufe des Unikats; leer ohne Pool oder ohne Quelle.
static func _describe_base(
	equipment: GridEquipmentItemDef, content: GameContent, texts: UniqueInfoConfig
) -> String:
	var affixes := content.gear_affixes
	var pool := affixes.get_pool(equipment.equipment_slot)
	var table := content.get_boss_loot_table(equipment.unique.boss_id)
	if pool == null or table == null or table.gear_source == null:
		return ""
	var names := PackedStringArray()
	for entry in pool.base_values:
		var affix := affixes.get_affix(entry.affix_id)
		names.append(affix.display_name if affix != null else String(entry.affix_id))
	var window := table.gear_source.get_window(equipment.unique.source_tier)
	var tiers := GearDropInfoBuilder.describe_tiers(
		window.worst_tier, window.best_tier, content.dungeon.info_ui
	)
	return texts.piece_base_format.format(
		{"names": _join_alternatives(names, texts), "tiers": tiers}
	)


## „Sockel: beim Fund bis 2 gewürfelt, in der Schmiede bis 4“ für eine Item-Art mit Sockeln (wie
## `GearRoll.roll_socket_count`), sonst „Sockel: keine“.
static func _describe_sockets(
	equipment: GridEquipmentItemDef, content: GameContent, texts: UniqueInfoConfig
) -> String:
	var sockets := content.socket_config
	if sockets == null or not sockets.socket_slots.has(equipment.equipment_slot):
		return texts.piece_no_sockets_text
	var values := {
		"find_max": str(maxi(sockets.find_socket_chances.size() - 1, 0)),
		"max": str(sockets.max_sockets),
	}
	return texts.piece_sockets_format.format(values)


## Je Unikat mit Selbstbrand eine Zeile mit seinem Anteil, dann die Regeln des Brandes; ohne ein
## solches Unikat ein leerer Abschnitt.
static func _build_self_burn(
	uniques: Array[GridEquipmentItemDef], texts: UniqueInfoConfig
) -> InfoSection:
	var section := InfoSection.create(texts.self_burn_heading, InfoSection.Category.UNIQUES)
	for equipment in uniques:
		var share := SelfBurnRule.total_share(equipment.unique.rules)
		if share <= 0.0:
			continue
		if section.lines.is_empty():
			section.with_heading_color(equipment.unique.accent_color)
		var values := {"name": equipment.display_name, "percent": _percent(share)}
		section.add(InfoLine.create(texts.self_burn_piece_format.format(values)))
	if section.lines.is_empty():
		return section
	for line in texts.self_burn_lines:
		section.add(InfoLine.create(line))
	return section


## Die Begriffe mit „i“-Tooltip, wie auf der Seite „Begriffe“.
static func _build_terms(info_ui: DungeonInfoUiConfig, texts: UniqueInfoConfig) -> InfoSection:
	var section := InfoSection.create(texts.terms_heading, InfoSection.Category.UNIQUES)
	for term in texts.terms:
		var tooltip_values := {
			"explanation": term.explanation,
			"affected": term.affected_abilities,
			"boosted_by": term.boosted_by,
		}
		var line_text := info_ui.term_line_format.format(
			{"term": term.term, "explanation": term.explanation}
		)
		section.add(
			(
				InfoLine
				. create(line_text)
				. with_tooltip(info_ui.term_tooltip_format.format(tooltip_values))
				. with_swatch(term.color)
			)
		)
	return section


## „Leben, Rüstung oder Lebensraub“: Komma zwischen den ersten, „oder“ vor dem letzten.
static func _join_alternatives(names: PackedStringArray, texts: UniqueInfoConfig) -> String:
	if names.size() < 2:
		return texts.name_separator.join(names)
	var first := texts.name_separator.join(names.slice(0, names.size() - 1))
	return first + texts.alternative_separator + names[names.size() - 1]


## Ein Anteil (0,015) als Prozentzahl ("1,5").
static func _percent(fraction: float) -> String:
	return UpgradeStrengthTexts.format_number(roundf(fraction * 10000.0) / 100.0)


## Ein Abschnitt der Seite mit diesen Zeilen; `values` werden in die Zeilen eingesetzt.
static func _create_list(heading: String, lines: Array[String], values: Dictionary) -> InfoSection:
	var section := InfoSection.create(heading, InfoSection.Category.UNIQUES)
	for line in lines:
		section.add(InfoLine.create(line.format(values)))
	return section
