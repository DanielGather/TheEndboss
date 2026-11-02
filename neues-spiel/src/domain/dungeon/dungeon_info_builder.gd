class_name DungeonInfoBuilder
extends RefCounted
## Baut den Inhalt der Dungeon-Info-Box (PRD Fähigkeiten-Upgrades 11.3) aus den Inhalten des Spiels:
## Regeln, Werte im Dungeon, Heilung, Gegner mit ihren Effekten, Elites und Affixe, Beute und die
## möglichen Upgrades. Reine Rechnung (Regel 5): Nichts steht fest im Code, alles kommt aus
## Resources und bestehenden Daten; ein neues Affix, ein neuer Modifikator, Gegner-Effekt oder Drop
## erscheint ohne Änderung hier. Die Texte stammen aus `DungeonInfoUiConfig`.


## Der Inhalt für diesen Dungeon und diese Stufe. `full_stats` sind die Endwerte des Charakters mit
## Ausrüstung, `dungeon_stats` die im Dungeon (`DungeonStatCalc`), `ability_names` die Namen der
## Fähigkeiten (aus `AbilityListUiConfig`).
static func build(
	game_content: GameContent,
	dungeon: DungeonDef,
	tier: int,
	full_stats: FinalStats,
	dungeon_stats: FinalStats,
	ability_list_ui: AbilityListUiConfig
) -> DungeonInfoData:
	var content := game_content.dungeon
	var texts := content.info_ui
	var data := DungeonInfoData.new()
	data.title = texts.build_title(dungeon.display_name, tier)
	var enemies := _collect_enemies(content, dungeon, tier)
	data.add_section(_build_rules(content, dungeon, tier, texts))
	data.add_section(_build_stats(full_stats, dungeon_stats, content.stat_weights, texts))
	data.add_section(_build_healing(content, enemies, ability_list_ui, texts))
	data.add_section(_build_enemies(enemies, texts))
	data.add_section(_build_elites(content, dungeon, tier, texts))
	data.add_section(_build_drops(game_content, enemies, texts))
	data.add_section(_build_upgrades(content, texts))
	return data


static func _build_rules(
	content: DungeonContent, dungeon: DungeonDef, tier: int, texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.rules_heading)
	section.add(InfoLine.create(dungeon.end_condition.describe(texts)))
	for modifier in content.find_modifiers(dungeon.get_modifier_ids(tier)):
		section.add(
			InfoLine.create(
				texts.modifier_line_format.format(
					{"label": modifier.label, "description": modifier.description}
				)
			)
		)
	return section


## Nur die Werte, deren Gewicht nicht 1 ist und die sich dadurch ändern ("Lebensraub 10 % → 5 %").
static func _build_stats(
	full_stats: FinalStats,
	dungeon_stats: FinalStats,
	weights: DungeonStatWeights,
	texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.stats_heading)
	for definition in Stats.get_definitions():
		var full := full_stats.get_breakdown(definition.key).total
		var in_dungeon := dungeon_stats.get_breakdown(definition.key).total
		if weights.get_weight(definition.key) == 1.0 or is_equal_approx(full, in_dungeon):
			continue
		var line := (
			InfoLine
			. create(
				(
					texts
					. stat_line_format
					. format(
						{
							"stat": definition.label,
							"full": Stats.format_stat_value(definition.format, full),
							"dungeon": Stats.format_stat_value(definition.format, in_dungeon),
						}
					)
				),
				InfoLine.Tone.WORSE if in_dungeon < full else InfoLine.Tone.BETTER
			)
		)
		section.add(line)
	return section


static func _build_healing(
	content: DungeonContent,
	enemies: Array[EnemyInfo],
	ability_list_ui: AbilityListUiConfig,
	texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.healing_heading)
	var rules := content.lifesteal_rules
	if not rules.enabled:
		section.add(InfoLine.create(texts.lifesteal_off_text, InfoLine.Tone.WORSE))
		return section
	var cap_percent := UpgradeStrengthTexts.format_number(rules.max_heal_per_sec_ratio * 100.0)
	section.add(
		InfoLine.create(
			texts.lifesteal_cap_format.format({"percent": cap_percent}), InfoLine.Tone.WORSE
		)
	)
	var partial_names := _find_partial_lifesteal_names(content, ability_list_ui)
	if not partial_names.is_empty():
		section.add(
			InfoLine.create(
				texts.partial_lifesteal_format.format({"abilities": ", ".join(partial_names)}),
				InfoLine.Tone.WORSE
			)
		)
	for debuff in _collect_debuffs(enemies):
		section.add(
			InfoLine.create(
				texts.debuff_line_format.format(
					{"name": debuff.display_name, "description": debuff.describe()}
				),
				InfoLine.Tone.WORSE
			)
		)
	return section


## Die Namen der Fähigkeiten, deren Treffer nur teilweise Lebensraub auslösen.
static func _find_partial_lifesteal_names(
	content: DungeonContent, ability_list_ui: AbilityListUiConfig
) -> Array[String]:
	var names: Array[String] = []
	var coefficients: Dictionary[DungeonAbility.Id, float] = {
		DungeonAbility.Id.FIREWAVE: content.abilities.firewave.traits.lifesteal_coefficient,
		DungeonAbility.Id.FLAME_CLOAK: content.abilities.flame_cloak.traits.lifesteal_coefficient,
		DungeonAbility.Id.METEOR_SHOWER:
		content.abilities.meteor_shower.traits.lifesteal_coefficient,
		DungeonAbility.Id.FIRESTORM: content.abilities.firestorm.traits.lifesteal_coefficient,
	}
	for ability_id in coefficients:
		if coefficients[ability_id] < 1.0:
			names.append(ability_list_ui.get_display(ability_id).display_name)
	return names


static func _build_enemies(enemies: Array[EnemyInfo], texts: DungeonInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.enemies_heading)
	for enemy_info in enemies:
		var timing := ""
		if enemy_info.available_from_sec > 0.0:
			timing = texts.enemy_timing_format.format(
				{"minute": UpgradeStrengthTexts.format_number(enemy_info.available_from_sec / 60.0)}
			)
		var text := texts.enemy_line_format.format(
			{"name": enemy_info.enemy.display_name, "timing": timing}
		)
		var effect := _describe_effect(enemy_info.enemy)
		if not effect.is_empty():
			text += texts.enemy_effect_format.format({"effect": effect})
		section.add(InfoLine.create(text))
	return section


## Der besondere Effekt eines Gegners in einer Zeile (leer, wenn er keinen hat).
static func _describe_effect(enemy: EnemyDef) -> String:
	if enemy is MageEnemyDef and (enemy as MageEnemyDef).on_hit_debuff != null:
		return (enemy as MageEnemyDef).on_hit_debuff.describe()
	return ""


static func _collect_debuffs(enemies: Array[EnemyInfo]) -> Array[HealingReductionDef]:
	var debuffs: Array[HealingReductionDef] = []
	for enemy_info in enemies:
		var mage := enemy_info.enemy as MageEnemyDef
		if mage != null and mage.on_hit_debuff != null and not debuffs.has(mage.on_hit_debuff):
			debuffs.append(mage.on_hit_debuff)
	return debuffs


static func _build_elites(
	content: DungeonContent, dungeon: DungeonDef, tier: int, texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.elites_heading)
	var elite := content.create_resolver().resolve(dungeon, null, tier).elite
	var chance := EliteRoll.get_chance(elite, tier, 0.0)
	if chance <= 0.0:
		return section
	section.add(
		InfoLine.create(
			texts.elite_chance_format.format(
				{"percent": UpgradeStrengthTexts.format_number(roundf(chance * 100.0))}
			)
		)
	)
	var count_line := _describe_affix_count(elite, tier, texts)
	if not count_line.is_empty():
		section.add(InfoLine.create(count_line))
	for affix in content.affixes:
		if affix.min_tier > tier:
			continue
		section.add(
			(
				InfoLine
				. create(
					texts.affix_line_format.format(
						{"name": affix.display_name, "description": affix.describe()}
					)
				)
				. with_swatch(affix.color)
			)
		)
	return section


## Die Zahl der Affixe auf dieser Stufe: der Eintrag mit der höchsten passenden `from_tier`.
static func _describe_affix_count(
	elite: EliteConfig, tier: int, texts: DungeonInfoUiConfig
) -> String:
	var best: EliteAffixCount = null
	for entry in elite.affix_count:
		if entry.from_tier <= tier and (best == null or entry.from_tier > best.from_tier):
			best = entry
	if best == null:
		return ""
	if best.min_count == best.max_count:
		return texts.elite_affix_fixed_format.format({"count": str(best.min_count)})
	return texts.elite_affix_range_format.format(
		{"min": str(best.min_count), "max": str(best.max_count)}
	)


## Die Beute aus `EnemyDef.drops` der Gegner dieser Stufe (das bestehende Drop-System, keine zweite
## Liste), zusammengefasst oder je Gegner, dazu die EXP-Orbs.
static func _build_drops(
	game_content: GameContent, enemies: Array[EnemyInfo], texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.drops_heading)
	var display := game_content.dungeon.drop_display
	for drop_entry in _collect_drops(enemies, display.merge_same_items):
		var item := game_content.get_item(drop_entry.item_id)
		var chance := drop_entry.chance
		var percent := ""
		if display.show_percent:
			percent = texts.drop_percent_format.format(
				{"percent": UpgradeStrengthTexts.format_number(roundf(chance * 100.0))}
			)
		var line := (
			InfoLine
			. create(
				(
					texts
					. drop_line_format
					. format(
						{
							"item": item.display_name if item != null else drop_entry.item_id,
							"frequency": texts.get_frequency_text(display.get_frequency(chance)),
							"percent": percent,
							"quantity": _describe_quantity(drop_entry, texts),
							"source": _describe_source(drop_entry, enemies.size(), texts),
						}
					)
				)
			)
		)
		if item != null:
			line.with_icon(item.icon_ref)
		section.add(line)
	if not section.lines.is_empty() or not enemies.is_empty():
		section.add(InfoLine.create(texts.exp_orbs_text))
	return section


static func _collect_drops(enemies: Array[EnemyInfo], merge: bool) -> Array[DropInfo]:
	var found: Array[DropInfo] = []
	for enemy_info in enemies:
		for drop in enemy_info.enemy.drops:
			var existing: DropInfo = null
			if merge:
				existing = _find_drop(found, drop.item_id)
			if existing == null:
				existing = DropInfo.create(drop.item_id)
				found.append(existing)
			existing.add_source(enemy_info.enemy, drop)
	return found


static func _find_drop(found: Array[DropInfo], item_id: String) -> DropInfo:
	for drop_info in found:
		if drop_info.item_id == item_id:
			return drop_info
	return null


static func _describe_quantity(drop_info: DropInfo, texts: DungeonInfoUiConfig) -> String:
	if drop_info.quantity_min == drop_info.quantity_max:
		return texts.quantity_single_format.format({"count": str(drop_info.quantity_min)})
	return texts.quantity_range_format.format(
		{"min": str(drop_info.quantity_min), "max": str(drop_info.quantity_max)}
	)


static func _describe_source(
	drop_info: DropInfo, enemy_count: int, texts: DungeonInfoUiConfig
) -> String:
	if drop_info.source_names.size() >= enemy_count:
		return texts.source_all_text
	return texts.source_some_format.format({"enemies": ", ".join(drop_info.source_names)})


## Alle Upgrades des Pools nach Seltenheit gruppiert, einklappbar (Ersatzkarten bleiben außen vor).
static func _build_upgrades(content: DungeonContent, texts: DungeonInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.upgrades_heading, true)
	for rarity: UpgradeRarity.Rarity in UpgradeRarity.Rarity.values():
		var names: Array[String] = []
		for option in content.abilities.upgrades:
			if (
				option.rarity == rarity
				and not content.upgrade_pool.filler_upgrade_ids.has(option.id)
			):
				names.append(option.label)
		if names.is_empty():
			continue
		section.add(InfoLine.create(texts.get_upgrade_group_text(rarity), InfoLine.Tone.SUBHEADING))
		for upgrade_name in names:
			section.add(InfoLine.create(upgrade_name))
	return section


## Die Gegner dieser Stufe mit der Zeit, ab der sie im Pool sind: Pool-Einträge (Director) und die
## Gegner der festen Wellen; jeder einmal, mit dem frühesten Zeitpunkt.
static func _collect_enemies(
	content: DungeonContent, dungeon: DungeonDef, tier: int
) -> Array[EnemyInfo]:
	var found: Array[EnemyInfo] = []
	for entry in dungeon.get_enemy_pool(tier):
		if entry.min_tier <= tier:
			_add_enemy(found, content.get_enemy(entry.enemy_id), entry.available_from_sec)
	for wave in dungeon.scripted_waves:
		for spawn in wave.spawns:
			_add_enemy(found, content.get_enemy(spawn.enemy_id), wave.start_at_sec)
	return found


static func _add_enemy(found: Array[EnemyInfo], enemy: EnemyDef, from_sec: float) -> void:
	if enemy == null:
		return
	for existing in found:
		if existing.enemy == enemy:
			existing.available_from_sec = minf(existing.available_from_sec, from_sec)
			return
	found.append(EnemyInfo.create(enemy, from_sec))
