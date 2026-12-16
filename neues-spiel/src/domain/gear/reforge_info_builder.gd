class_name ReforgeInfoBuilder
extends RefCounted
## Die Seite „Schmiede“ in der Enzyklopädie (PRD Item-Umschmieden 8, Regel 12): die Werkbank, Neu
## würfeln mit Kosten und Gewichten, die sechs Essenzen mit Tier-Fenster und Fundort, die
## Herkunfts-Grenze je Herkunft, Sockel hinzufügen, Qualität neu würfeln, die vier Schritte mit
## Boss-Ressource (Item-Umbau Teil 3), Verderben mit seinen
## Ausgängen und Chancen und die Begriffe mit „i“. Texte aus der `ReforgeInfoConfig` an der
## `DungeonInfoUiConfig`, Zahlen aus `ReforgeConfig`, `ItemCorruptionConfig`, `EssenceConfig`, den
## `GearSourceDef` der Herkünfte und den Elite-Tabellen der Dungeons. Reine Funktion (Regel 5).


## Die Abschnitte der Seite; ohne Texte oder ohne `ReforgeConfig` keine.
static func build(content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var info_ui := content.dungeon.info_ui if content.dungeon != null else null
	var reforge := content.reforge_config
	if info_ui == null or info_ui.reforge_info == null or reforge == null:
		return sections
	var texts := info_ui.reforge_info
	var step_names := PackedStringArray()
	for action in reforge.actions:
		step_names.append(action.display_name)
	var intro := _create_list(
		texts.intro_heading, texts.intro_lines, {"steps": texts.name_separator.join(step_names)}
	)
	sections.append(intro.with_heading_color(texts.accent_color))
	sections.append(_build_reroll(content, texts))
	sections.append(_build_essences(content, texts))
	sections.append(_build_cap(content, texts))
	sections.append(_build_sockets(content, texts))
	sections.append(_build_quality(content, texts))
	sections.append(_build_boss_steps(content, texts))
	if reforge.corruption != null:
		sections.append(_build_corruption(content, texts))
	sections.append(_build_terms(info_ui, texts))
	return sections


## Was „Neu würfeln“ tut, was ein Wurf kostet (Barren nach Herkunft) und wie das Tier im Fenster
## fällt.
static func _build_reroll(content: GameContent, texts: ReforgeInfoConfig) -> InfoSection:
	var reforge := content.reforge_config
	var section := _create_step(&"reroll", texts.reroll_lines, {}, content)
	var origins_by_ingot: Dictionary[String, PackedStringArray] = {}
	for origin_ingot in reforge.origin_ingots:
		if not origins_by_ingot.has(origin_ingot.ingot_item_id):
			origins_by_ingot[origin_ingot.ingot_item_id] = PackedStringArray()
		origins_by_ingot[origin_ingot.ingot_item_id].append(
			_origin_name(origin_ingot.origin_id, content)
		)
	var groups := PackedStringArray()
	for ingot_id in origins_by_ingot:
		var group_values := {
			"ingot": content.get_display_name(ingot_id),
			"origins": texts.name_separator.join(origins_by_ingot[ingot_id]),
		}
		groups.append(texts.ingot_group_format.format(group_values))
	var cost_values := {
		"count": str(reforge.reroll_ingot_count), "ingots": texts.separator.join(groups)
	}
	section.add(InfoLine.create(texts.reroll_cost_format.format(cost_values)))
	var better := reforge.better_tier_weight_factor / (1.0 + reforge.better_tier_weight_factor)
	var weight_values := {
		"worse": str(roundi((1.0 - better) * 100.0)), "better": str(roundi(better * 100.0))
	}
	section.add(InfoLine.create(texts.reroll_weights_format.format(weight_values)))
	return section


## Je Essenz ihr Fenster und wo sie bei Elite-Gegnern fällt, darunter die Stückzahl-Affixe, die
## nicht jede Essenz erlaubt.
static func _build_essences(content: GameContent, texts: ReforgeInfoConfig) -> InfoSection:
	var section := _create_list(texts.essences_heading, texts.essences_lines, {})
	var essences := content.essence_config.essences
	for essence in essences:
		var values := {
			"essence": content.get_display_name(essence.item_id),
			"tiers": _describe_tiers(essence.get_tier_window(), content),
			"sources": _describe_essence_sources(essence.item_id, content, texts),
		}
		var line := InfoLine.create(texts.essence_line_format.format(values))
		var item := content.get_item(essence.item_id)
		if item != null:
			line.with_icon(item.icon_ref)
		section.add(line)
	section.add(InfoLine.create(texts.count_affix_rule_text))
	var count_affix_ids: Array[StringName] = []
	for essence in essences:
		for affix_id in essence.count_affix_ids:
			if not count_affix_ids.has(affix_id):
				count_affix_ids.append(affix_id)
	for affix_id in count_affix_ids:
		var allowing := PackedStringArray()
		for essence in essences:
			if essence.count_affix_ids.has(affix_id):
				allowing.append(content.get_display_name(essence.item_id))
		if allowing.size() == essences.size():
			continue
		var values := {
			"affix": _describe_count_affix(affix_id, content),
			"essences": texts.name_separator.join(allowing),
		}
		section.add(InfoLine.create(texts.count_affix_essences_format.format(values)))
	return section


## „ · im Dungeon: Krypta ab Stufe 3, Friedhof auf Stufe 1–5“ aus den Auswahl-Einträgen der
## Elite-Tabellen (dieselben Stufen wie in Truhen und beim Schatz-Goblin).
static func _describe_essence_sources(
	essence_item_id: String, content: GameContent, texts: ReforgeInfoConfig
) -> String:
	var parts := PackedStringArray()
	for dungeon in content.dungeon.get_dungeons_sorted():
		if dungeon.loot == null or dungeon.loot.elite_bonus_table == null:
			continue
		for entry in dungeon.loot.elite_bonus_table.weighted:
			if entry == null or entry.item_id != essence_item_id:
				continue
			var values := {
				"dungeon": dungeon.display_name,
				"tier": str(entry.min_tier),
				"min": str(entry.min_tier),
				"max": str(entry.max_tier),
			}
			var template := texts.essence_source_always_format
			if entry.max_tier > 0:
				template = texts.essence_source_band_format
			elif entry.min_tier > 1:
				template = texts.essence_source_from_format
			parts.append(template.format(values))
	if parts.is_empty():
		return texts.essence_no_source_text
	return texts.essence_sources_format.format({"sources": texts.name_separator.join(parts)})


## Die Regel, die Grenze je Herkunft und ein Beispiel mit der besten Essenz auf der ersten
## Herkunft, deren Grenze sie schneidet.
static func _build_cap(content: GameContent, texts: ReforgeInfoConfig) -> InfoSection:
	var section := _create_list(texts.cap_heading, texts.cap_lines, {})
	var caps := PackedStringArray()
	var best_essence: EssenceDef = null
	for essence in content.essence_config.essences:
		if best_essence == null or essence.reforge_best_tier < best_essence.reforge_best_tier:
			best_essence = essence
	var example := ""
	for origin_ingot in content.reforge_config.origin_ingots:
		var cap := _origin_cap(origin_ingot.origin_id, content)
		if cap <= 0:
			continue
		var origin_name := _origin_name(origin_ingot.origin_id, content)
		caps.append(texts.cap_part_format.format({"origin": origin_name, "tier": str(cap)}))
		if example.is_empty() and best_essence != null and cap > best_essence.reforge_best_tier:
			var example_values := {
				"essence": content.get_display_name(best_essence.item_id),
				"tiers": _describe_tiers(best_essence.get_tier_window(), content),
				"origin": origin_name,
				"tier": str(ItemReforge.get_effective_window(best_essence, cap).best_tier),
			}
			example = texts.cap_example_format.format(example_values)
	section.add(InfoLine.create(texts.caps_format.format({"caps": texts.separator.join(caps)})))
	if not example.is_empty():
		section.add(InfoLine.create(example))
	return section


## Welche Teile Sockel bekommen, bis wie viele, und was der erste, zweite, … kostet.
static func _build_sockets(content: GameContent, texts: ReforgeInfoConfig) -> InfoSection:
	var sockets := content.socket_config
	var slot_names := PackedStringArray()
	for slot in sockets.socket_slots:
		slot_names.append(GearInfoBuilder.get_slot_name(slot, content))
	var values := {"slots": texts.name_separator.join(slot_names), "max": str(sockets.max_sockets)}
	var section := _create_step(&"add_socket", texts.socket_lines, values, content)
	var reforge := content.reforge_config
	var costs := PackedStringArray()
	for cost_index in reforge.socket_costs.size():
		var cost_values := {
			"number": str(cost_index + 1),
			"count": str(reforge.socket_costs[cost_index]),
			"item": content.get_display_name(reforge.socket_item_id),
		}
		costs.append(texts.socket_cost_format.format(cost_values))
	section.add(
		InfoLine.create(texts.socket_costs_format.format({"costs": texts.separator.join(costs)}))
	)
	return section


## Kosten und Regeln des Qualitäts-Wurfs, darunter die Chancen des Funds in der Farbe der Stufe.
static func _build_quality(content: GameContent, texts: ReforgeInfoConfig) -> InfoSection:
	var reforge := content.reforge_config
	var quality_config := content.quality_config
	var confirm_def := quality_config.get_tier_def(reforge.quality_confirm_from)
	var values := {
		"count": str(reforge.quality_cost),
		"item": content.get_display_name(reforge.quality_item_id),
		"confirm": confirm_def.display_name if confirm_def != null else "",
	}
	var section := _create_step(&"reroll_quality", texts.quality_lines, values, content)
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		var tier_def := quality_config.get_tier_def(tier)
		if tier_def == null:
			continue
		var chance_values := {
			"quality": tier_def.display_name,
			"chance": _percent(quality_config.get_find_chance(tier)),
		}
		section.add(
			InfoLine.create(texts.quality_chance_format.format(chance_values)).with_color(
				tier_def.color
			)
		)
	return section


## Kosten und Regeln des Verderbens, je Ausgang mit Gewicht über 0 seine Chance und Wirkung (Zerfall
## als schlechter Ausgang), das Fenster des dritten Affixes je Herkunft und der Verweis auf die
## Seite der Schwarzglut.
static func _build_corruption(content: GameContent, texts: ReforgeInfoConfig) -> InfoSection:
	var corruption := content.reforge_config.corruption
	var values := {
		"count": str(corruption.currency_cost),
		"item": content.get_display_name(corruption.currency_item_id),
	}
	var section := _create_step(&"corrupt", texts.corruption_lines, values, content)
	section.heading = texts.corruption_heading
	section.with_heading_color(corruption.corrupted_text_color)
	for result: ItemCorruption.Result in ItemCorruption.Result.values():
		if corruption.get_weight(result) <= 0:
			continue
		var outcome_values := {
			"name": corruption.get_outcome_name(result),
			"percent": _percent(corruption.get_chance(result)),
			"description": corruption.get_outcome_description(result),
		}
		var tone := (
			InfoLine.Tone.WORSE if result == ItemCorruption.Result.DECAY else InfoLine.Tone.NORMAL
		)
		section.add(InfoLine.create(texts.outcome_format.format(outcome_values), tone))
	var windows := PackedStringArray()
	for origin_ingot in content.reforge_config.origin_ingots:
		var cap := _origin_cap(origin_ingot.origin_id, content)
		if cap <= 0:
			continue
		var window := GearTierWindowDef.new()
		window.best_tier = cap
		window.worst_tier = mini(
			cap + corruption.third_affix_window_width - 1, GearAffixDef.TIER_COUNT
		)
		var part_values := {
			"origin": _origin_name(origin_ingot.origin_id, content),
			"tiers": _describe_tiers(window, content),
		}
		windows.append(texts.third_affix_part_format.format(part_values))
	section.add(
		InfoLine.create(
			texts.third_affix_windows_format.format({"windows": texts.separator.join(windows)})
		)
	)
	section.add(InfoLine.create(texts.corruption_more_text))
	return section


## Die Begriffe mit „i“-Tooltip, wie auf der Seite „Begriffe“.
static func _build_terms(info_ui: DungeonInfoUiConfig, texts: ReforgeInfoConfig) -> InfoSection:
	var section := InfoSection.create(texts.terms_heading, InfoSection.Category.SMITHING)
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


## Die Schritte mit Boss-Ressource: was für alle gilt, dann je Schritt Name, Ressource (mit
## Symbol) und Beschreibung aus der `ReforgeActionDef`, darunter je Boss, der die Ressource fallen
## lässt, die Menge je Stufe aus seiner Material-Tabelle.
static func _build_boss_steps(content: GameContent, texts: ReforgeInfoConfig) -> InfoSection:
	var section := _create_list(texts.boss_steps_heading, texts.boss_steps_lines, {})
	var resources := get_boss_resources(content.reforge_config)
	for action_id in resources:
		var action := content.reforge_config.get_action(action_id)
		if action == null:
			continue
		var item_id := resources[action_id]
		var values := {
			"step": action.display_name,
			"item": content.get_display_name(item_id),
			"description": action.description,
		}
		var line := InfoLine.create(texts.boss_step_format.format(values))
		var item := content.get_item(item_id)
		if item != null:
			line.with_icon(item.icon_ref)
		section.add(line)
		for encounter in content.boss_encounters:
			var amounts := _describe_boss_amounts(
				item_id, encounter, texts, content.dungeon.info_ui.boss_conditions
			)
			if amounts.is_empty():
				continue
			var source_values := {
				"item": content.get_display_name(item_id),
				"boss": encounter.display_name,
				"amounts": amounts,
			}
			section.add(InfoLine.create(texts.boss_step_source_format.format(source_values)))
	return section


## Je Schritt mit Boss-Ressource (ID der `ReforgeActionDef`) die ID seiner Ressource, in der
## Reihenfolge der Werkbank.
static func get_boss_resources(reforge: ReforgeConfig) -> Dictionary[StringName, String]:
	return {
		&"afterglow": reforge.afterglow_item_id,
		&"hold": reforge.hold_item_id,
		&"transfer": reforge.transfer_item_id,
		&"choose": reforge.choice_item_id,
	}


## „ohne Bedingung: mit 50 % 1 Stück · mit 1 Bedingung: 1 Stück · …“ aus der Material-Tabelle des
## Bosses; gibt er immer dasselbe (Archivar), „2 Stück je Sieg“; leer, wenn er die Ressource
## nicht fallen lässt.
static func _describe_boss_amounts(
	item_id: String,
	encounter: BossEncounterConfig,
	texts: ReforgeInfoConfig,
	boss_conditions: BossConditionTextConfig
) -> String:
	if encounter == null or encounter.material_loot == null:
		return ""
	var tier_count := encounter.tiers.get_tier_count() if encounter.tiers != null else 1
	var first_amount := _describe_amount_on_tier(item_id, encounter.material_loot, 1, texts)
	var is_always_the_same := true
	var parts := PackedStringArray()
	for tier in range(1, tier_count + 1):
		var amount := _describe_amount_on_tier(item_id, encounter.material_loot, tier, texts)
		is_always_the_same = is_always_the_same and amount == first_amount
		if not amount.is_empty():
			var conditions := boss_conditions.describe_tier(tier, tier_count)
			parts.append(
				texts.boss_step_conditions_format.format(
					{"conditions": conditions, "amount": amount}
				)
			)
	if is_always_the_same and not first_amount.is_empty():
		return texts.boss_step_untiered_format.format({"amount": first_amount})
	return texts.separator.join(parts)


## Was die Tabelle auf dieser Stufe von dem Item gibt: sichere Mengen, dann Mengen mit Chance.
static func _describe_amount_on_tier(
	item_id: String, table: LootTableDef, tier: int, texts: ReforgeInfoConfig
) -> String:
	var parts := PackedStringArray()
	for entry in table.guaranteed:
		if entry != null and entry.item_id == item_id and entry.is_active_on_tier(tier):
			parts.append(texts.boss_step_amount_format.format({"count": _describe_count(entry)}))
	for entry in table.independent:
		if entry != null and entry.item_id == item_id and entry.is_active_on_tier(tier):
			var values := {
				"percent": UpgradeStrengthTexts.format_number(entry.drop_chance_percent),
				"count": _describe_count(entry),
			}
			parts.append(texts.boss_step_chance_format.format(values))
	return texts.name_separator.join(parts)


## „2“ oder „1–3“.
static func _describe_count(entry: LootEntryDef) -> String:
	if entry.quantity_min == entry.quantity_max:
		return str(entry.quantity_min)
	return "%d–%d" % [entry.quantity_min, entry.quantity_max]


## Ein Abschnitt für einen Schritt der Werkbank: sein Name als Überschrift in seiner Akzentfarbe,
## darunter diese Zeilen.
static func _create_step(
	action_id: StringName, lines: Array[String], values: Dictionary, content: GameContent
) -> InfoSection:
	var action := content.reforge_config.get_action(action_id)
	var heading := action.display_name if action != null else String(action_id)
	var section := _create_list(heading, lines, values)
	if action != null:
		section.with_heading_color(action.accent_color)
	return section


## Das beste Tier, das diese Herkunft geben kann; 0 ohne Quelle.
static func _origin_cap(origin_id: String, content: GameContent) -> int:
	var source := GearOrigin.find_source(origin_id, content)
	return source.get_best_tier() if source != null else 0


## Der Name einer Herkunft: Boss oder Dungeon, sonst ihre ID.
static func _origin_name(origin_id: String, content: GameContent) -> String:
	var boss_names := content.get_boss_names()
	if boss_names.has(origin_id):
		return boss_names[origin_id]
	for dungeon in content.dungeon.dungeons:
		if dungeon != null and dungeon.id == origin_id:
			return dungeon.display_name
	return origin_id


## „T6“ oder „T6 bis T5“, wie auf der Seite „Beute“.
static func _describe_tiers(window: GearTierWindowDef, content: GameContent) -> String:
	return GearDropInfoBuilder.describe_tiers(
		window.worst_tier, window.best_tier, content.dungeon.info_ui
	)


## „+1 Geschoss“: der Wert eines Stückzahl-Affixes wie im Infokasten, sonst seine ID.
static func _describe_count_affix(affix_id: StringName, content: GameContent) -> String:
	var affix := content.gear_affixes.get_affix(affix_id) if content.gear_affixes != null else null
	if affix == null or affix.has_tiers():
		return String(affix_id)
	var count := float((affix as CountGearAffixDef).count)
	return GearAffixLines.describe_value(affix, count, content.gear_affixes)


## Ein Anteil (0,25) als Prozentzahl ("25").
static func _percent(fraction: float) -> String:
	return UpgradeStrengthTexts.format_number(roundf(fraction * 10000.0) / 100.0)


## Ein Abschnitt der Seite mit diesen Zeilen; `values` werden in die Zeilen eingesetzt.
static func _create_list(heading: String, lines: Array[String], values: Dictionary) -> InfoSection:
	var section := InfoSection.create(heading, InfoSection.Category.SMITHING)
	for line in lines:
		section.add(InfoLine.create(line.format(values)))
	return section
