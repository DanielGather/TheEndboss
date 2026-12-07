class_name GearInfoBuilder
extends RefCounted
## Die Seite „Ausrüstung und Affixe“ im Regeln-Fenster und in der Enzyklopädie (PRD Item-Affixe 8,
## Regel 12): wie ein Stück aufgebaut ist (mit einem Beispiel aus dem Infokasten, `GearAffixLines`),
## die Tiers und je Affix seine sechs Bereiche, was jede Item-Art tragen kann, welche Tiers in
## welchem Dungeon und bei welchem Boss fallen (Wortlaut wie auf der Seite „Beute“,
## `GearDropInfoBuilder.describe_window`), Qualität und Sockel beim Fund und die Begriffe mit „i“.
## Texte aus der `GearInfoConfig` an der `DungeonInfoUiConfig`, Zahlen aus den Configs des Spiels.
## Reine Funktion (Regel 5).


## Die Abschnitte der Seite; ohne Texte oder Affixe keine.
static func build(content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var info_ui := content.dungeon.info_ui if content.dungeon != null else null
	if info_ui == null or info_ui.gear_info == null or content.gear_affixes == null:
		return sections
	var texts := info_ui.gear_info
	var affixes := content.gear_affixes
	var category := InfoSection.Category.ITEM_AFFIXES
	var factor := UpgradeStrengthTexts.format_number(affixes.base_value_factor)
	var build := _create_list(
		texts.build_heading,
		texts.build_lines,
		{"count": str(GearAffixConfig.AFFIXES_PER_PIECE), "factor": factor}
	)
	build.with_heading_color(texts.accent_color)
	var example := _describe_example(content, texts)
	if not example.is_empty():
		build.add(InfoLine.create(example))
	sections.append(build)
	sections.append(
		_create_list(
			texts.tiers_heading,
			texts.tiers_lines,
			{"tiers": str(GearAffixDef.TIER_COUNT), "factor": factor}
		)
	)
	var ranges := InfoSection.create(texts.ranges_heading, category)
	for affix in affixes.affixes:
		ranges.add(InfoLine.create(_describe_ranges(affix, affixes, texts)))
	sections.append(ranges)
	sections.append(_build_pools(content, texts))
	sections.append_array(_build_sources(content, texts))
	sections.append(_build_find(content, texts))
	sections.append(_build_terms(info_ui, texts))
	return sections


## „Beispiel: Leben +43,2 (T2, 30–39 · +20 % Qualität)“, wie im Infokasten; leer, wenn es den Affix
## des Beispiels nicht gibt.
static func _describe_example(content: GameContent, texts: GearInfoConfig) -> String:
	var affix := content.gear_affixes.get_affix(texts.example_affix_id)
	if affix == null or not affix.has_tiers():
		return ""
	var rolled := RolledAffix.create(affix.id, texts.example_tier, texts.example_roll_t)
	var quality_factor := content.quality_config.get_stat_factor(texts.example_quality)
	var line := GearAffixLines.build_line(rolled, false, content.gear_affixes, quality_factor)
	return texts.example_format.format({"line": "%s %s" % [line.text, line.tier_text]})


## „Leben: T6 6–15 · … · T1 36–45“; ein Affix in Prozent mit „(%)“ am Namen, ein Stückzahl-Affix
## als „+1 Geschoss: ohne Tier, fester Wert“.
static func _describe_ranges(
	affix: GearAffixDef, affixes: GearAffixConfig, texts: GearInfoConfig
) -> String:
	if not affix.has_tiers():
		var count := float((affix as CountGearAffixDef).count)
		return texts.count_line_format.format(
			{"value": GearAffixLines.describe_value(affix, count, affixes)}
		)
	var parts := PackedStringArray()
	for tier in range(GearAffixDef.TIER_COUNT, 0, -1):
		var tier_range := affix.get_tier_range(tier)
		(
			parts
			. append(
				(
					texts
					. tier_range_format
					. format(
						{
							"tier": str(tier),
							"min": GearAffixLines.format_range_number(affix, tier_range.x),
							"max": GearAffixLines.format_range_number(affix, tier_range.y),
						}
					)
				)
			)
		)
	var affix_name := affix.display_name
	if _is_percent(affix):
		affix_name = texts.percent_name_format.format({"name": affix_name})
	return texts.range_line_format.format(
		{"name": affix_name, "ranges": texts.range_separator.join(parts)}
	)


## Stehen die Werte dieses Affixes in Prozent? Charakterwerte nach ihrem Format, Schadens- und
## Tempo-Affixe immer (`GearAffixValues`).
static func _is_percent(affix: GearAffixDef) -> bool:
	var stat_affix := affix as StatGearAffixDef
	if stat_affix == null:
		return true
	return Stats.get_definition(stat_affix.stat_key).format == Stats.StatFormat.PERCENT


## Je Item-Art eine Zeile mit ihren Grundwerten und Affixen; ein Affix mit kleinerem Gewicht als der
## häufigste im Pool ist „selten“.
static func _build_pools(content: GameContent, texts: GearInfoConfig) -> InfoSection:
	var affixes := content.gear_affixes
	var section := _create_list(texts.pools_heading, texts.pools_lines, {})
	for slot in GearAffixConfig.GEAR_SLOTS:
		var pool := affixes.get_pool(slot)
		if pool == null:
			continue
		var base_names := PackedStringArray()
		for entry in pool.base_values:
			base_names.append(_affix_name(entry.affix_id, affixes))
		var highest_weight := 0.0
		for entry in pool.affixes:
			highest_weight = maxf(highest_weight, entry.weight)
		var affix_names := PackedStringArray()
		for entry in pool.affixes:
			var affix_name := _affix_name(entry.affix_id, affixes)
			if entry.weight < highest_weight:
				affix_name = texts.rare_format.format({"name": affix_name})
			affix_names.append(affix_name)
		var line := (
			InfoLine
			. create(
				(
					texts
					. pool_line_format
					. format(
						{
							"slot": get_slot_name(slot, content),
							"bases": _join_alternatives(base_names, texts),
							"affixes": texts.name_separator.join(affix_names),
						}
					)
				)
			)
		)
		var piece := _find_piece(slot, content)
		if piece != null:
			line.with_icon(piece.icon_ref)
		section.add(line)
	return section


## Die Gewichte im Fenster, dann je Dungeon und je Boss ein Abschnitt mit seinen Fenstern (eine
## Zeile je Fenster, damit nichts mitten in „Stufe 6–9“ umbricht) und seinen Stückzahl-Affixen.
static func _build_sources(content: GameContent, texts: GearInfoConfig) -> Array[InfoSection]:
	var intro := _create_list(texts.sources_heading, texts.sources_lines, {})
	var factor := content.gear_affixes.better_tier_weight_factor
	intro.add(
		InfoLine.create(
			texts.weights_format.format(
				{
					"three": _describe_weights(3, factor, texts),
					"two": _describe_weights(2, factor, texts)
				}
			)
		)
	)
	var sections: Array[InfoSection] = [intro]
	for dungeon in content.dungeon.get_dungeons_sorted():
		if dungeon.loot != null and dungeon.loot.gear != null and dungeon.loot.gear.source != null:
			var gear_source := dungeon.loot.gear.source
			sections.append(_build_source(dungeon.display_name, gear_source, content, texts))
	var boss_names := content.get_boss_names()
	for loot_table in content.boss_loot_tables:
		if loot_table != null and loot_table.gear_source != null:
			var boss_name: String = boss_names.get(loot_table.boss_id, loot_table.boss_id)
			sections.append(_build_source(boss_name, loot_table.gear_source, content, texts))
	return sections


## Die Anteile eines Fensters mit `width` Tiers vom schlechtesten zum besten („57 % · 29 % · 14 %“).
static func _describe_weights(width: int, factor: float, texts: GearInfoConfig) -> String:
	var weights: Array[float] = []
	var total := 0.0
	for step in width:
		weights.append(pow(factor, step))
		total += weights[step]
	var parts := PackedStringArray()
	for weight in weights:
		parts.append(
			texts.weight_percent_format.format({"percent": str(roundi(weight / total * 100.0))})
		)
	return texts.range_separator.join(parts)


## Die Fenster einer Quelle, je eine Zeile, darunter ihre Stückzahl-Affixe (wenn sie welche gibt).
static func _build_source(
	source_name: String, source: GearSourceDef, content: GameContent, texts: GearInfoConfig
) -> InfoSection:
	var section := InfoSection.create(
		texts.source_heading_format.format({"source": source_name}),
		InfoSection.Category.ITEM_AFFIXES
	)
	for window_index in source.windows.size():
		section.add(
			InfoLine.create(
				GearDropInfoBuilder.describe_window(source, window_index, content.dungeon.info_ui)
			)
		)
	if source.count_affix_gates.is_empty():
		return section
	var gates := PackedStringArray()
	for gate in source.count_affix_gates:
		var gate_values := {
			"name": _affix_name(gate.affix_id, content.gear_affixes), "from": str(gate.from_tier)
		}
		gates.append(texts.count_gate_format.format(gate_values))
	section.add(
		InfoLine.create(
			texts.source_count_format.format({"names": texts.name_separator.join(gates)})
		)
	)
	return section


## Die Chancen der Qualitäten beim Fund in ihrer Farbe, dann die Sockel.
static func _build_find(content: GameContent, texts: GearInfoConfig) -> InfoSection:
	var section := _create_list(texts.find_heading, texts.find_lines, {})
	var quality_config := content.quality_config
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		var tier_def := quality_config.get_tier_def(tier)
		if tier_def == null:
			continue
		var template := texts.quality_format
		if tier == ItemQuality.Tier.NORMAL:
			template = texts.quality_normal_format
		elif tier == ItemQuality.Tier.ARTWORK:
			template = texts.quality_artwork_format
		var values := {
			"quality": tier_def.display_name,
			"chance": _percent(quality_config.get_find_chance(tier)),
			"bonus": _percent(tier_def.stat_bonus),
		}
		section.add(InfoLine.create(template.format(values)).with_color(tier_def.color))
	var sockets := content.socket_config
	var chances := PackedStringArray()
	for socket_count in sockets.find_socket_chances.size():
		var template := texts.socket_count_format if socket_count > 0 else texts.no_socket_format
		(
			chances
			. append(
				(
					template
					. format(
						{
							"count": str(socket_count),
							"percent": _percent(sockets.find_socket_chances[socket_count]),
						}
					)
				)
			)
		)
	var slot_names := PackedStringArray()
	for slot in sockets.socket_slots:
		slot_names.append(get_slot_name(slot, content))
	(
		section
		. add(
			(
				InfoLine
				. create(
					(
						texts
						. sockets_format
						. format(
							{
								"slots": texts.name_separator.join(slot_names),
								"chances": texts.range_separator.join(chances),
							}
						)
					)
				)
			)
		)
	)
	section.add(InfoLine.create(texts.sockets_hint))
	return section


## Die Begriffe mit „i“-Tooltip, wie auf der Seite „Begriffe“.
static func _build_terms(info_ui: DungeonInfoUiConfig, texts: GearInfoConfig) -> InfoSection:
	var section := InfoSection.create(texts.terms_heading, InfoSection.Category.ITEM_AFFIXES)
	for term in texts.terms:
		var tooltip_text := (
			info_ui
			. term_tooltip_format
			. format(
				{
					"explanation": term.explanation,
					"affected": term.affected_abilities,
					"boosted_by": term.boosted_by,
				}
			)
		)
		var line_text := info_ui.term_line_format.format(
			{"term": term.term, "explanation": term.explanation}
		)
		section.add(InfoLine.create(line_text).with_tooltip(tooltip_text).with_swatch(term.color))
	return section


## Das neutrale Teil dieser Item-Art, das in einem Dungeon fällt (sein Name steht für die Item-Art),
## oder `null`.
static func _find_piece(
	slot: GridEquipmentItemDef.EquipmentSlot, content: GameContent
) -> GridEquipmentItemDef:
	for dungeon in content.dungeon.get_dungeons_sorted():
		if dungeon.loot == null or dungeon.loot.gear == null:
			continue
		for piece in dungeon.loot.gear.pieces:
			var item := content.get_item(piece.item_id) as GridEquipmentItemDef
			if item != null and item.equipment_slot == slot:
				return item
	return null


## Der Name der Item-Art: der Name ihres neutralen Teils („Helm“), sonst der Schlüssel der Art.
static func get_slot_name(slot: GridEquipmentItemDef.EquipmentSlot, content: GameContent) -> String:
	var piece := _find_piece(slot, content)
	if piece != null:
		return piece.display_name
	return GridEquipmentItemDef.EquipmentSlot.keys()[slot]


## „Leben, Barriere oder Lebensregeneration“: Komma zwischen den ersten, „oder“ vor dem letzten.
static func _join_alternatives(names: PackedStringArray, texts: GearInfoConfig) -> String:
	if names.size() < 2:
		return texts.name_separator.join(names)
	var last := names[names.size() - 1]
	return texts.name_separator.join(names.slice(0, names.size() - 1)) + texts.base_separator + last


static func _affix_name(affix_id: StringName, affixes: GearAffixConfig) -> String:
	var affix := affixes.get_affix(affix_id)
	return affix.display_name if affix != null else String(affix_id)


## Ein Anteil (0,25) als Prozentzahl ("25").
static func _percent(fraction: float) -> String:
	return UpgradeStrengthTexts.format_number(roundf(fraction * 10000.0) / 100.0)


## Ein Abschnitt der Seite mit diesen Zeilen; `values` werden in die Zeilen eingesetzt.
static func _create_list(heading: String, lines: Array[String], values: Dictionary) -> InfoSection:
	var section := InfoSection.create(heading, InfoSection.Category.ITEM_AFFIXES)
	for line in lines:
		section.add(InfoLine.create(line.format(values)))
	return section
