class_name DungeonInfoBuilder
extends RefCounted
## Baut den Inhalt der Dungeon-Info-Box (PRD Fähigkeiten-Upgrades 11.3) aus den Inhalten des Spiels:
## Regeln, Werte im Dungeon, Heilung, Gegner mit ihren Effekten, Elites und Affixe, Beute und die
## möglichen Upgrades. Reine Rechnung (Regel 5): Nichts steht fest im Code, alles kommt aus
## Resources und bestehenden Daten; ein neues Affix, ein neuer Modifikator, Gegner-Effekt oder Drop
## erscheint ohne Änderung hier. Die Texte stammen aus `DungeonInfoUiConfig`.


## Der Inhalt für diesen Dungeon und diese Stufe. `full_stats` sind die Endwerte des Charakters mit
## Ausrüstung, `dungeon_stats` die im Dungeon (`DungeonStatCalc`), `ability_names` die Namen der
## Fähigkeiten (aus `AbilityListUiConfig`). `known_rune_word_ids` sind die Runenwörter, die der
## Spieler kennt; die übrigen stehen auf ihrer Seite als „???“. `hidden_talent_ids`: Zauber, deren
## Talentbaum samt Meisterkarten verdeckt ist (Fertigkeits-Rune nie gehabt, `TalentInfoBuilder`).
static func build(
	game_content: GameContent,
	dungeon: DungeonDef,
	tier: int,
	full_stats: FinalStats,
	dungeon_stats: FinalStats,
	ability_list_ui: AbilityListUiConfig,
	known_rune_word_ids: PackedStringArray = PackedStringArray(),
	hidden_talent_ids: Array[StringName] = []
) -> DungeonInfoData:
	var content := game_content.dungeon
	var texts := content.info_ui
	var data := DungeonInfoData.new()
	data.title = texts.build_title(dungeon.display_name, tier)
	var enemies := _collect_enemies(content, dungeon, tier)
	data.add_section(_build_rules(content, dungeon, tier, texts))
	for growth_section in TierGrowthInfoBuilder.build(content, dungeon, tier, texts):
		data.add_section(growth_section)
	data.add_section(_build_stats(full_stats, dungeon_stats, content.stat_weights, texts))
	data.add_section(_build_healing(content, enemies, ability_list_ui, texts))
	for ability_section in _build_abilities(
		ability_list_ui, texts, game_content.dungeon.abilities.firestorm.vulnerability_percent
	):
		data.add_section(ability_section)
	data.add_section(_build_blink(content.dungeon_config.blink, texts))
	for upgrade_section in _build_upgrades(content, game_content.mastery, texts, hidden_talent_ids):
		data.add_section(upgrade_section)
	for build_section in SpellBuildInfoBuilder.build(game_content):
		data.add_section(build_section)
	for waypoint_section in WaypointInfoBuilder.build(game_content):
		data.add_section(waypoint_section)
	data.add_section(_build_terms(ability_list_ui, texts))
	var elements := game_content.element_config
	for enemy_section in _build_enemies(content, dungeon, tier, enemies, texts, elements):
		data.add_section(enemy_section)
	data.add_section(_build_elites(content, dungeon, tier, texts, elements))
	data.add_section(_build_affixes(content, tier, texts))
	data.add_section(_build_drops(game_content, enemies, dungeon, tier, texts))
	for gear_section in GearDropInfoBuilder.build(game_content, dungeon, tier, texts):
		data.add_section(gear_section)
	for item_affix_section in GearInfoBuilder.build(game_content):
		data.add_section(item_affix_section)
	for reforge_section in ReforgeInfoBuilder.build(game_content):
		data.add_section(reforge_section)
	for unique_section in UniqueInfoBuilder.build(game_content):
		data.add_section(unique_section)
	for goblin_section in TreasureGoblinInfoBuilder.build(game_content, dungeon, texts):
		data.add_section(goblin_section)
	for chest_section in ChestInfoBuilder.build(game_content, dungeon, tier, texts):
		data.add_section(chest_section)
	for rare_section in RareLootInfoBuilder.build(game_content, dungeon, texts):
		data.add_section(rare_section)
	for consumable_section in ConsumableInfoBuilder.build(game_content, texts):
		data.add_section(consumable_section)
	for relic_section in RelicInfoBuilder.build(game_content):
		data.add_section(relic_section)
	for rune_section in RuneInfoBuilder.build(game_content):
		data.add_section(rune_section)
	for corruption_section in CorruptionInfoBuilder.build(game_content):
		data.add_section(corruption_section)
	for trigger_section in TriggerInfoBuilder.build(game_content):
		data.add_section(trigger_section)
	for word_section in RuneWordInfoBuilder.build(game_content, known_rune_word_ids):
		data.add_section(word_section)
	for salvage_section in SalvageInfoBuilder.build(game_content):
		data.add_section(salvage_section)
	for essence_section in EssenceInfoBuilder.build(game_content):
		data.add_section(essence_section)
	for frame_section in FrameInfoBuilder.build(game_content):
		data.add_section(frame_section)
	for shop_section in ShopInfoBuilder.build(game_content):
		data.add_section(shop_section)
	for artwork_section in _build_artwork_effects(game_content):
		data.add_section(artwork_section)
	for talent_section in TalentInfoBuilder.build(game_content.mastery, texts, hidden_talent_ids):
		data.add_section(talent_section)
	for ladder_section in LadderInfoBuilder.build(game_content, texts):
		data.add_section(ladder_section)
	for passive_section in _build_passive_tree(game_content.passive_tree, texts):
		data.add_section(passive_section)
	for passive_section in PassiveTreeInfoBuilder.build(
		game_content.passive_tree, texts.passive_bonus_line_format
	):
		data.add_section(passive_section)
	for transformation_section in _build_transformations(content, texts):
		data.add_section(transformation_section)
	for element_section in ElementInfoBuilder.build(game_content):
		data.add_section(element_section)
	for vocation_section in VocationInfoBuilder.build(game_content):
		data.add_section(vocation_section)
	for meter_section in DamageMeterInfoBuilder.build(texts):
		data.add_section(meter_section)
	return data


## Der Passivbaum (Regel 12): wie Level und Punkte funktionieren und was die Schlüsselknoten tun.
static func _build_passive_tree(
	config: PassiveTreeConfig, texts: DungeonInfoUiConfig
) -> Array[InfoSection]:
	var intro := InfoSection.create(texts.passive_tree_heading, InfoSection.Category.PASSIVE_TREE)
	(
		intro
		. add(
			(
				InfoLine
				. create(
					(
						texts
						. passive_tree_intro_format
						. format(
							{
								"xp_per_kill":
								UpgradeStrengthTexts.format_number(config.xp_per_kill),
								"points_per_level": config.points_per_level,
								"max_level": config.max_level,
							}
						)
					)
				)
			)
		)
	)
	var keystones := InfoSection.create(
		texts.passive_keystones_heading, InfoSection.Category.PASSIVE_TREE
	)
	for keystone in config.keystones:
		keystones.add(InfoLine.create(_describe_keystone(keystone, texts)))
	return [intro, keystones] as Array[InfoSection]


static func _build_rules(
	content: DungeonContent, dungeon: DungeonDef, tier: int, texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.rules_heading, InfoSection.Category.OVERVIEW)
	section.add(InfoLine.create(dungeon.end_condition.describe(texts)))
	if dungeon.map != null:
		section.add(InfoLine.create(dungeon.map.rules_text))
	for modifier in content.find_modifiers(dungeon.get_modifier_ids(tier)):
		section.add(
			InfoLine.create(
				texts.modifier_line_format.format(
					{"label": modifier.label, "description": modifier.description}
				)
			)
		)
	var fixed_modifiers := content.find_modifiers(dungeon.get_modifier_ids(tier))
	for modifier in content.get_selectable_modifiers():
		if fixed_modifiers.has(modifier):
			continue
		(
			section
			. add(
				(
					InfoLine
					. create(
						(
							texts
							. selectable_modifier_line_format
							. format(
								{
									"label": modifier.label,
									"description": modifier.description,
									"bonus":
									GermanNumberFormat.format_whole_number(
										roundf(modifier.loot_bonus_percent)
									),
								}
							)
						)
					)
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
	var section := InfoSection.create(texts.stats_heading, InfoSection.Category.OVERVIEW)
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
	var section := InfoSection.create(texts.healing_heading, InfoSection.Category.OVERVIEW)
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
		DungeonAbility.Id.EMBER_QUAKE: content.abilities.ember_quake.traits.lifesteal_coefficient,
		DungeonAbility.Id.WORLD_BLAZE: content.abilities.world_blaze.traits.lifesteal_coefficient,
	}
	for ability_id in coefficients:
		if coefficients[ability_id] < 1.0:
			names.append(ability_list_ui.get_display(ability_id).display_name)
	return names


## Eine Karte je Gegner: wann er kommt, Leben, Schaden, Tempo, EXP, sein besonderer Effekt und
## Schwäche und Resistenz gegen die Elemente (`elements`). Die Werte sind die dieses Dungeons und
## dieser Stufe (Basiswerte der Ebenen), ohne die Skalierung über die Zeit.
static func _build_enemies(
	content: DungeonContent,
	dungeon: DungeonDef,
	tier: int,
	enemies: Array[EnemyInfo],
	texts: DungeonInfoUiConfig,
	elements: ElementConfig
) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var resolver := content.create_resolver()
	for enemy_info in enemies:
		# Die Werte dieser Stufe zu Beginn eines Laufs, mit dem Faktor gegenüber Stufe 1 (Wunsch von
		# Daniel vom 21.11.2026; vorher standen hier auf jeder Stufe die Werte von Stufe 1).
		var resolved := resolver.resolve(dungeon, enemy_info.enemy, tier)
		var base := resolved.enemy_def
		var enemy := base.scaled(
			EnemyStatMultipliers.compute(resolved.scaling, tier, 0.0), resolved.scaling.limits
		)
		var section := InfoSection.create(enemy.display_name, InfoSection.Category.ENEMIES)
		section.add(InfoLine.create(_describe_timing(enemy_info, texts)))
		section.add(
			_stat_line(
				texts.enemy_hp_format,
				TierGrowthInfoBuilder.with_factor(enemy.hp, base.hp, texts),
				texts.enemy_hp_color
			)
		)
		var damage_text := _describe_damage(enemy, base, texts)
		if not damage_text.is_empty():
			section.add(InfoLine.create(damage_text).with_swatch(texts.enemy_damage_color))
		section.add(
			_stat_line(
				texts.enemy_speed_format,
				TierGrowthInfoBuilder.with_factor(enemy.move_speed_px, base.move_speed_px, texts),
				texts.enemy_speed_color
			)
		)
		section.add(
			_stat_line(
				texts.enemy_xp_format,
				TierGrowthInfoBuilder.with_factor(enemy.xp_reward, base.xp_reward, texts),
				texts.enemy_xp_color
			)
		)
		var effect := _describe_effect(enemy, texts)
		if not effect.is_empty():
			section.add(
				InfoLine.create(
					texts.enemy_effect_format.format({"effect": effect}), InfoLine.Tone.WORSE
				)
			)
		var resistances := EnemyResistanceScaling.resolve(
			base.resistances, resolved.scaling, tier, null
		)
		for resistance_line in ElementInfoBuilder.describe_enemy(resistances, elements):
			section.add(resistance_line)
		sections.append(section)
	return sections


static func _describe_timing(enemy_info: EnemyInfo, texts: DungeonInfoUiConfig) -> String:
	if enemy_info.available_from_sec <= 0.0:
		return texts.enemy_from_start_text
	var minute := UpgradeStrengthTexts.format_number(enemy_info.available_from_sec / 60.0)
	return texts.enemy_timing_format.format({"minute": minute})


static func _stat_line(format: String, value_text: String, color: Color) -> InfoLine:
	return InfoLine.create(format.format({"value": value_text})).with_swatch(color)


## Der Schaden eines Gegners mit der Pause zwischen zwei Angriffen (je nach Art), auf höheren Stufen
## mit dem Faktor gegenüber `base` (derselbe Gegner auf Stufe 1).
static func _describe_damage(enemy: EnemyDef, base: EnemyDef, texts: DungeonInfoUiConfig) -> String:
	var template := ""
	if enemy is MeleeEnemyDef:
		template = texts.enemy_contact_damage_format
	elif enemy is RangedEnemyDef:
		template = texts.enemy_arrow_damage_format
	elif enemy is MageEnemyDef:
		template = texts.enemy_laser_damage_format
	elif enemy is SpitterEnemyDef:
		template = texts.enemy_spit_damage_format
	else:
		return ""
	var attack := _attack_of(enemy)
	return (
		template
		. format(
			{
				"damage": TierGrowthInfoBuilder.with_factor(attack.x, _attack_of(base).x, texts),
				"seconds": UpgradeStrengthTexts.format_number(attack.y / 1000.0),
			}
		)
	)


## Schaden (x) und Pause in Millisekunden (y) des Angriffs eines Nahkämpfers, Schützen oder Magiers.
static func _attack_of(enemy: EnemyDef) -> Vector2:
	if enemy is MeleeEnemyDef:
		var melee := enemy as MeleeEnemyDef
		return Vector2(melee.contact_damage, melee.contact_damage_cooldown_ms)
	if enemy is RangedEnemyDef:
		var ranged := enemy as RangedEnemyDef
		return Vector2(ranged.arrow_damage, ranged.attack_cooldown_ms)
	if enemy is MageEnemyDef:
		var mage := enemy as MageEnemyDef
		return Vector2(mage.laser_damage, mage.laser_cooldown_ms)
	if enemy is SpitterEnemyDef:
		var spitter := enemy as SpitterEnemyDef
		return Vector2(spitter.glob_damage, spitter.attack_cooldown_ms)
	return Vector2.ZERO


## Der besondere Effekt eines Gegners in einer Zeile (leer, wenn er keinen hat).
static func _describe_effect(enemy: EnemyDef, texts: DungeonInfoUiConfig) -> String:
	if enemy is MageEnemyDef and (enemy as MageEnemyDef).on_hit_debuff != null:
		return (enemy as MageEnemyDef).on_hit_debuff.describe()
	if enemy is SpitterEnemyDef:
		var spitter := enemy as SpitterEnemyDef
		return (
			texts
			. enemy_puddle_effect_format
			. format(
				{
					"radius": UpgradeStrengthTexts.format_number(spitter.puddle_radius_px),
					"seconds":
					UpgradeStrengthTexts.format_number(spitter.puddle_duration_ms / 1000.0),
					"damage": UpgradeStrengthTexts.format_number(spitter.puddle_damage_per_second),
				}
			)
		)
	return ""


static func _collect_debuffs(enemies: Array[EnemyInfo]) -> Array[HealingReductionDef]:
	var debuffs: Array[HealingReductionDef] = []
	for enemy_info in enemies:
		var mage := enemy_info.enemy as MageEnemyDef
		if mage != null and mage.on_hit_debuff != null and not debuffs.has(mage.on_hit_debuff):
			debuffs.append(mage.on_hit_debuff)
	return debuffs


static func _build_elites(
	content: DungeonContent,
	dungeon: DungeonDef,
	tier: int,
	texts: DungeonInfoUiConfig,
	elements: ElementConfig
) -> InfoSection:
	var section := InfoSection.create(texts.elites_heading, InfoSection.Category.ELITES)
	var resolved := content.create_resolver().resolve(dungeon, null, tier)
	var elite := resolved.elite
	var chance := EliteRoll.get_chance(elite, tier, 0.0)
	if chance <= 0.0:
		return section
	section.add(InfoLine.create(texts.elite_description_text))
	var multipliers := elite.multipliers
	(
		section
		. add(
			(
				InfoLine
				. create(
					(
						texts
						. elite_strength_format
						. format(
							{
								"hp": UpgradeStrengthTexts.format_number(multipliers.hp),
								"damage": UpgradeStrengthTexts.format_number(multipliers.damage),
								"xp": UpgradeStrengthTexts.format_number(multipliers.xp_reward),
							}
						)
					)
				)
			)
		)
	)
	section.add(
		InfoLine.create(
			texts.elite_chance_format.format(
				{"percent": UpgradeStrengthTexts.format_number(roundf(chance * 100.0))}
			)
		)
	)
	var resistance_text := ElementInfoBuilder.describe_elite(
		multipliers, resolved.scaling, elements
	)
	if not resistance_text.is_empty():
		section.add(InfoLine.create(resistance_text))
	var count_line := describe_affix_count(elite, tier, texts)
	if not count_line.is_empty():
		section.add(InfoLine.create(count_line))
	return section


## Die Affixe, die auf dieser Stufe möglich sind, je mit Farbpunkt und Beschreibung.
static func _build_affixes(
	content: DungeonContent, tier: int, texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.affixes_heading, InfoSection.Category.AFFIXES)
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
static func describe_affix_count(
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
## Liste), zusammengefasst oder je Gegner, dazu der Elite-Bonus des Dungeons, die EXP-Orbs und der
## Magnet, wenn er an ist. Die Chancen der Gegner-Drops enthalten den Zuschlag der Stufe, den eine
## eigene Zeile nennt; der Elite-Bonus nicht.
static func _build_drops(
	game_content: GameContent,
	enemies: Array[EnemyInfo],
	dungeon: DungeonDef,
	tier: int,
	texts: DungeonInfoUiConfig
) -> InfoSection:
	var boost := DropChanceBoost.for_tier(dungeon, tier)
	var section := InfoSection.create(texts.drops_heading, InfoSection.Category.DROPS)
	if boost.is_active():
		section.add(
			InfoLine.create(texts.describe_drop_boost(texts.tier_drop_bonus_format, dungeon))
		)
	var display := game_content.dungeon.drop_display
	for drop_entry in _collect_drops(enemies, display.merge_same_items, boost):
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
	_add_elite_bonus(section, game_content, dungeon, texts)
	if not section.lines.is_empty() or not enemies.is_empty():
		section.add(InfoLine.create(texts.exp_orbs_text))
	var magnet := game_content.dungeon.dungeon_config.magnet
	if magnet.enabled:
		var interval := UpgradeStrengthTexts.format_number(magnet.interval_s)
		section.add(InfoLine.create(texts.magnet_format.format({"interval": interval})))
	return section


## Je Eintrag des Elite-Bonus (`DungeonLootConfig.elite_bonus_table`, unabhängige Einträge) eine
## Zeile mit Chance, Menge, Stufe und Pech-Ausgleich (`PityRulesConfig`), danach die Auswahl mit
## ihrer Chance (`weighted_chance_percent`) und je Eintrag Menge und Stufen.
static func _add_elite_bonus(
	section: InfoSection, game_content: GameContent, dungeon: DungeonDef, texts: DungeonInfoUiConfig
) -> void:
	if dungeon.loot == null or dungeon.loot.elite_bonus_table == null:
		return
	for entry in dungeon.loot.elite_bonus_table.independent:
		var item := game_content.get_item(entry.item_id)
		var quantity := texts.quantity_single_format.format({"count": str(entry.quantity_min)})
		if entry.quantity_max != entry.quantity_min:
			quantity = texts.quantity_range_format.format(
				{"min": str(entry.quantity_min), "max": str(entry.quantity_max)}
			)
		var tier_text := ""
		if entry.min_tier > 1:
			tier_text = texts.elite_bonus_tier_format.format({"tier": str(entry.min_tier)})
		var pity_text := ""
		var rule := game_content.dungeon.pity_rules.find_rule(entry.pity_key)
		if rule != null:
			var pity_format := CountText.pick(
				rule.guarantee_after,
				texts.elite_bonus_pity_one_format,
				texts.elite_bonus_pity_format
			)
			pity_text = pity_format.format({"count": str(rule.guarantee_after)})
		var line := (
			InfoLine
			. create(
				(
					texts
					. elite_bonus_format
					. format(
						{
							"item": item.display_name if item != null else entry.item_id,
							"percent":
							UpgradeStrengthTexts.format_number(entry.drop_chance_percent),
							"quantity": quantity,
							"tier": tier_text,
							"pity": pity_text,
						}
					)
				)
			)
		)
		if item != null:
			line.with_icon(item.icon_ref)
		section.add(line)
	# Die Auswahl des Bonus, z. B. eine Essenz nach Stufe (PRD Item-Umschmieden 4.4).
	var table := dungeon.loot.elite_bonus_table
	var pick_values := {
		"percent": UpgradeStrengthTexts.format_number(table.weighted_chance_percent),
		"count": str(table.pick_count),
	}
	LootInfoLines.add_weighted(
		section, table, texts.elite_bonus_pick_format.format(pick_values), game_content, texts
	)


static func _collect_drops(
	enemies: Array[EnemyInfo], merge: bool, boost: DropChanceBoost
) -> Array[DropInfo]:
	var found: Array[DropInfo] = []
	for enemy_info in enemies:
		for drop in enemy_info.enemy.drops:
			var existing: DropInfo = null
			if merge:
				existing = _find_drop(found, drop.item_id)
			if existing == null:
				existing = DropInfo.create(drop.item_id)
				found.append(existing)
			existing.add_source(enemy_info.enemy, drop, boost)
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


## Die Seite der Kunstwerk-Effekte (PRD Crafting-Qualität 7.4): erst der Hinweis, dann je Effekt
## Name und Erklärung mit den echten Zahlen. Texte und Zahlen stammen aus der `QualityConfig` und
## den Effekt-Configs, nicht aus dem Dungeon.
static func _build_artwork_effects(game_content: GameContent) -> Array[InfoSection]:
	var quality_config := game_content.quality_config
	var sections: Array[InfoSection] = []
	var note_section := InfoSection.create(
		quality_config.info_effects_heading, InfoSection.Category.ARTWORK
	)
	note_section.add(InfoLine.create(quality_config.info_effects_hint))
	sections.append(note_section)
	sections.append_array(_build_effect_sections(game_content.artwork_effect_pool, game_content))
	var forge_pool := game_content.forge_artwork_effect_pool
	if forge_pool != null:
		sections.append(
			InfoSection.create(
				quality_config.info_forge_effects_heading, InfoSection.Category.ARTWORK
			)
		)
		sections.append_array(_build_effect_sections(forge_pool, game_content))
	return sections


## Je Effekt des Pools ein Abschnitt: Name mit Chance, darunter die Erklärung mit echten Zahlen und,
## wenn er am Geschoss hängt, mit welchen Zaubern er nicht wirkt.
static func _build_effect_sections(
	pool: ArtworkEffectPool, game_content: GameContent
) -> Array[InfoSection]:
	var quality_config := game_content.quality_config
	var sections: Array[InfoSection] = []
	for pool_entry in pool.entries:
		var heading := (
			quality_config
			. info_effect_chance_format
			. format(
				{
					"name": pool_entry.effect.display_name,
					"chance":
					(
						"%s %%"
						% UpgradeStrengthTexts.format_number(
							pool.get_chance(pool_entry.effect.id) * 100.0
						)
					),
				}
			)
		)
		var effect_section := InfoSection.create(heading, InfoSection.Category.ARTWORK)
		effect_section.add(InfoLine.create(pool_entry.effect.describe()))
		var limit := SpellFit.describe_artwork_limit(pool_entry.effect, game_content)
		if not limit.is_empty():
			effect_section.add(InfoLine.create(limit))
		sections.append(effect_section)
	return sections


## Eine Karte je Fähigkeit: Beschreibung und der Hinweis, womit man sie verbessert.
static func _build_abilities(
	ability_list_ui: AbilityListUiConfig,
	texts: DungeonInfoUiConfig,
	firestorm_vulnerability_percent: float
) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var displays: Array[AbilityDisplay] = [
		ability_list_ui.fireball,
		ability_list_ui.firewave,
		ability_list_ui.flame_cloak,
		ability_list_ui.meteor_shower,
		ability_list_ui.firestorm,
		ability_list_ui.ember_quake,
		ability_list_ui.world_blaze,
	]
	for display in displays:
		var section := InfoSection.create(display.display_name, InfoSection.Category.ABILITIES)
		section.add(InfoLine.create(display.description))
		if display == ability_list_ui.firestorm or display == ability_list_ui.world_blaze:
			section.add(
				InfoLine.create(
					ability_list_ui.format_vulnerability(firestorm_vulnerability_percent)
				)
			)
		section.add(InfoLine.create(texts.ability_hint_heading, InfoLine.Tone.BETTER))
		for hint_item in display.upgrade_hint.split(" · "):
			section.add(InfoLine.create(texts.ability_hint_item_format.format({"item": hint_item})))
		sections.append(section)
	return sections


## Blink (Leertaste): was er tut, mit den Zahlen der `BlinkConfig` (Regel 12).
static func _build_blink(blink: BlinkConfig, texts: DungeonInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.blink_heading, InfoSection.Category.ABILITIES)
	var description := (
		texts
		. blink_description_format
		. format(
			{
				"distance": UpgradeStrengthTexts.format_number(blink.distance),
				"cooldown_s": UpgradeStrengthTexts.format_number(blink.base_cooldown_s),
				"invulnerable_s":
				UpgradeStrengthTexts.format_number(blink.invulnerability_duration_s),
			}
		)
	)
	section.add(InfoLine.create(description))
	return section


## Die Begriffe der Werte; ein "i" hinter jedem erklärt, was er bedeutet und was ihn erhöht.
static func _build_terms(
	ability_list_ui: AbilityListUiConfig, texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.terms_heading, InfoSection.Category.TERMS)
	for term in ability_list_ui.terms:
		var tooltip_text := (
			texts
			. term_tooltip_format
			. format(
				{
					"explanation": term.explanation,
					"affected": term.affected_abilities,
					"boosted_by": term.boosted_by,
				}
			)
		)
		section.add(
			(
				InfoLine
				. create(
					texts.term_line_format.format(
						{"term": term.term, "explanation": term.explanation}
					)
				)
				. with_tooltip(tooltip_text)
				. with_swatch(term.color)
			)
		)
	return section


## Alle Upgrades des Pools, ein Abschnitt je Seltenheit (Ersatzkarten bleiben außen vor). Eine
## Karte, die Talente voraussetzt, nennt sie; die Karte eines verdeckten Baums ist eine Zeile
## `upgrade_hidden_card_text`.
static func _build_upgrades(
	content: DungeonContent,
	mastery: MasteryPoolConfig,
	texts: DungeonInfoUiConfig,
	hidden_talent_ids: Array[StringName]
) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	for rarity in UpgradeRarity.DISPLAY_ORDER:
		var rarity_color := content.upgrade_pool.get_color(rarity)
		var section := InfoSection.create(
			texts.get_upgrade_group_text(rarity), InfoSection.Category.UPGRADES
		)
		section.with_heading_color(rarity_color)
		for option in content.abilities.upgrades:
			if (
				option.rarity == rarity
				and not content.upgrade_pool.filler_upgrade_ids.has(option.id)
			):
				if TalentInfoBuilder.is_hidden_card(option, mastery, hidden_talent_ids):
					section.add(InfoLine.create(texts.upgrade_hidden_card_text))
					continue
				section.add(
					InfoLine.create(option.label).with_swatch(rarity_color).with_color(rarity_color)
				)
				section.add(InfoLine.create(option.description))
				if not option.required_mastery_nodes.is_empty():
					section.add(InfoLine.create(_describe_required_talents(option, mastery, texts)))
		sections.append(section)
	return sections


## Die Seite „Wandlungen“ (PRD Fähigkeiten-Wandlung 8): die Regeln, dann je Fähigkeit ihre
## Wandlungen mit Wirkung und Preis (in der Beschreibung), in der Farbe der Wandlung.
static func _build_transformations(
	content: DungeonContent, texts: DungeonInfoUiConfig
) -> Array[InfoSection]:
	var color := content.upgrade_pool.get_color(UpgradeRarity.Rarity.TRANSFORMATION)
	var rules := InfoSection.create(
		texts.transformation_rules_heading, InfoSection.Category.TRANSFORMATIONS
	)
	rules.with_heading_color(color)
	for rule_text in texts.transformation_rules:
		rules.add(InfoLine.create(rule_text))
	var sections: Array[InfoSection] = [rules]
	for base in content.abilities.upgrades:
		var section := InfoSection.create(
			texts.transformation_group_format.format({"ability": base.label}),
			InfoSection.Category.TRANSFORMATIONS
		)
		section.with_heading_color(color)
		for option in content.abilities.upgrades:
			if option.is_transformation() and option.transforms_option_id == base.id:
				section.add(InfoLine.create(option.label).with_swatch(color).with_color(color))
				section.add(InfoLine.create(option.description))
		if not section.lines.is_empty():
			sections.append(section)
	return sections


## "Nur mit den Talenten Sonnenfeuer, Meisterkarte": die Namen der verlangten Knoten.
static func _describe_required_talents(
	option: AbilityUpgradeOption, mastery: MasteryPoolConfig, texts: DungeonInfoUiConfig
) -> String:
	var names: PackedStringArray = []
	for node_id in option.required_mastery_nodes:
		var node := mastery.find_node(node_id)
		names.append(node.display_name if node != null else String(node_id))
	return texts.upgrade_requires_talents_format.format({"talents": ", ".join(names)})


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


## Ein Schlüsselknoten: Name und Beschreibung, dahinter seine Werte (Glaskanone), falls er welche
## gibt.
static func _describe_keystone(keystone: PassiveKeystoneDef, texts: DungeonInfoUiConfig) -> String:
	var line := texts.passive_keystone_format.format(
		{"name": keystone.display_name, "description": keystone.description}
	)
	var bonus_lines := PassiveBonusText.build_lines(
		keystone.bonus.get_stats(),
		keystone.bonus.get_percent_stats(),
		texts.passive_bonus_line_format
	)
	if bonus_lines.is_empty():
		return line
	return line + texts.passive_keystone_bonuses_format.format({"bonuses": ", ".join(bonus_lines)})
