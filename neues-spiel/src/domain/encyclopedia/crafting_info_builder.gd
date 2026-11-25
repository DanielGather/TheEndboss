class_name CraftingInfoBuilder
extends RefCounted
## Die Handwerks-Seiten der Enzyklopädie: Schmelzen, Schmieden und Juwelier (Ablauf, Rezepte,
## Berufslevel), Qualität und Verbessern. Texte aus der `EncyclopediaInfoConfig`, Zahlen aus den
## Configs des Spiels. Reine Funktion (Regel 5).


static func build(
	content: GameContent,
	texts: EncyclopediaInfoConfig,
	hidden_item_ids: PackedStringArray = PackedStringArray()
) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	sections.append_array(_build_smelting(content, texts))
	sections.append_array(_build_smithing(content, texts))
	sections.append_array(_build_jewelcrafting(content, texts))
	sections.append_array(_build_quality(content, texts))
	sections.append_array(_build_upgrades(content, texts, hidden_item_ids))
	return sections


static func _build_smelting(
	content: GameContent, texts: EncyclopediaInfoConfig
) -> Array[InfoSection]:
	var category := InfoSection.Category.SMELTING
	var smelter := content.smelter_config
	var lines: Array[String] = []
	for line in texts.smelting_lines:
		(
			lines
			. append(
				(
					line
					. format(
						{
							"coal": content.get_display_name(smelter.coal_item_id),
							"coal_count": str(smelter.coal_per_ingot),
							"saving": str(smelter.coal_ore_saving),
						}
					)
				)
			)
		)
	var recipes: Array[RecipeDef] = []
	recipes.assign(content.smelting_recipes)
	return [
		_build_flow(StationItemDef.StationType.SMELTER, lines, category, content, texts),
		_build_recipes(recipes, category, content, texts),
		_build_skill(Skills.SkillType.SMELTING, category, content, texts),
	]


static func _build_smithing(
	content: GameContent, texts: EncyclopediaInfoConfig
) -> Array[InfoSection]:
	var category := InfoSection.Category.SMITHING
	var chances := InfoSection.create(texts.forge_chances_heading, category)
	for additive in content.forge_config.additives:
		var additive_name := texts.no_additive_text
		if not additive.item_id.is_empty():
			additive_name = content.get_display_name(additive.item_id)
		var parts := PackedStringArray()
		var additive_chances := additive.get_chances()
		for tier in additive_chances:
			if additive_chances[tier] <= 0.0:
				continue
			var chance := {
				"quality": content.quality_config.get_tier_def(tier).display_name,
				"percent": _percent(additive_chances[tier]),
			}
			parts.append(texts.chance_format.format(chance))
		var values := {"name": additive_name, "chances": texts.separator.join(parts)}
		chances.add(InfoLine.create(texts.forge_chance_format.format(values)))
	var recipes: Array[RecipeDef] = []
	recipes.assign(content.smithing_recipes)
	return [
		_build_flow(
			StationItemDef.StationType.FORGE, texts.smithing_lines, category, content, texts
		),
		chances,
		_build_recipes(recipes, category, content, texts),
		_build_skill(Skills.SkillType.SMITHING, category, content, texts),
	]


static func _build_jewelcrafting(
	content: GameContent, texts: EncyclopediaInfoConfig
) -> Array[InfoSection]:
	var category := InfoSection.Category.JEWELCRAFTING
	var recipes: Array[RecipeDef] = []
	recipes.assign(content.jewelcrafting_recipes)
	return [
		_build_flow(
			StationItemDef.StationType.JEWELER, texts.jewelcrafting_lines, category, content, texts
		),
		_build_recipes(recipes, category, content, texts),
		_build_skill(Skills.SkillType.JEWELCRAFTING, category, content, texts),
	]


static func _build_flow(
	station_type: StationItemDef.StationType,
	lines: Array[String],
	category: InfoSection.Category,
	content: GameContent,
	texts: EncyclopediaInfoConfig
) -> InfoSection:
	var station_name := ""
	for item in content.items:
		if item is StationItemDef and (item as StationItemDef).station_type == station_type:
			station_name = item.display_name
	var section := InfoSection.create(
		texts.station_heading_format.format({"station": station_name}), category
	)
	for line in lines:
		section.add(InfoLine.create(line))
	return section


## Die Rezepte nach Level, mit dem Symbol des Ergebnisses.
static func _build_recipes(
	recipes: Array[RecipeDef],
	category: InfoSection.Category,
	content: GameContent,
	texts: EncyclopediaInfoConfig
) -> InfoSection:
	var section := InfoSection.create(texts.recipes_heading, category)
	var sorted: Array[RecipeDef] = recipes.duplicate()
	sorted.sort_custom(
		func(first: RecipeDef, second: RecipeDef) -> bool:
			return first.required_level < second.required_level
	)
	for recipe in sorted:
		var item := content.get_item(recipe.output_item_id)
		var values := {
			"name": content.get_display_name(recipe.output_item_id),
			"level": str(recipe.required_level),
			"inputs": _describe_cost(recipe.inputs, content, texts),
			"xp": str(recipe.xp_reward),
			"stats": _describe_stats(item as GridEquipmentItemDef, texts),
		}
		var line := InfoLine.create(texts.recipe_format.format(values))
		if item != null:
			line.with_icon(item.icon_ref)
		section.add(line)
	return section


static func _describe_stats(item: GridEquipmentItemDef, texts: EncyclopediaInfoConfig) -> String:
	if item == null or item.stats == null:
		return ""
	var parts := PackedStringArray()
	for definition in Stats.get_definitions():
		var value := item.stats.get_value(definition.key)
		if value != 0.0:
			parts.append(Stats.format_bonus(definition, value))
	if parts.is_empty():
		return ""
	return texts.recipe_stats_format.format({"stats": texts.separator.join(parts)})


static func _describe_cost(
	cost: Array[RecipeInput], content: GameContent, texts: EncyclopediaInfoConfig
) -> String:
	var parts := PackedStringArray()
	for recipe_input in cost:
		var values := {
			"count": str(recipe_input.quantity),
			"name": content.get_display_name(recipe_input.item_id),
		}
		parts.append(texts.input_format.format(values))
	return texts.separator.join(parts)


static func _build_skill(
	skill_type: Skills.SkillType,
	category: InfoSection.Category,
	content: GameContent,
	texts: EncyclopediaInfoConfig
) -> InfoSection:
	var skill := content.get_skill_config(skill_type)
	var section := InfoSection.create(texts.skill_heading, category)
	var values := {
		"max": str(skill.max_level),
		"list": EncyclopediaInfoBuilder.join_numbers(skill.xp_per_level, texts),
	}
	section.add(InfoLine.create(texts.skill_format.format(values)))
	return section


static func _build_quality(
	content: GameContent, texts: EncyclopediaInfoConfig
) -> Array[InfoSection]:
	var category := InfoSection.Category.QUALITY
	var config := content.quality_config
	var tiers := InfoSection.create(texts.quality_heading, category)
	var chances := InfoSection.create(texts.jewelry_chances_heading, category)
	for tier_def in config.tiers:
		var bonus := {"quality": tier_def.display_name, "percent": _percent(tier_def.stat_bonus)}
		tiers.add(InfoLine.create(texts.quality_format.format(bonus)).with_color(tier_def.color))
		if tier_def.chance_max <= 0.0:
			continue
		var chance := {
			"quality": tier_def.display_name,
			"start": _percent(tier_def.chance_start),
			"max": _percent(tier_def.chance_max),
		}
		chances.add(InfoLine.create(texts.jewelry_chance_format.format(chance)))
	chances.add(
		InfoLine.create(config.info_level_hint.format({"levels": str(config.levels_to_max)}))
	)
	if config.pity_enabled:
		var pity := {
			"quality": config.get_tier_def(ItemQuality.Tier.MASTERWORK).display_name,
			"count": str(config.pity_threshold_masterwork),
		}
		chances.add(InfoLine.create(texts.pity_format.format(pity)))
	return [tiers, chances]


## Die Regeln und je Stück seine Stufen; Stücke mit denselben Stufen stehen in einer Zeile.
static func _build_upgrades(
	content: GameContent, texts: EncyclopediaInfoConfig, hidden_item_ids: PackedStringArray
) -> Array[InfoSection]:
	var category := InfoSection.Category.ITEM_UPGRADES
	var section := InfoSection.create(texts.upgrade_heading, category)
	for line in texts.upgrade_lines:
		section.add(InfoLine.create(line))
	var names_by_steps: Dictionary[String, PackedStringArray] = {}
	for upgrade in content.item_upgrade_config.upgrades:
		if upgrade.steps.is_empty():
			continue
		var parts := PackedStringArray()
		for step in upgrade.steps:
			var values := {
				"percent": UpgradeStrengthTexts.format_number(step.bonus_percent),
				"cost": _describe_cost(step.cost, content, texts),
			}
			parts.append(texts.upgrade_step_format.format(values))
		var steps_text := texts.separator.join(parts)
		var names: PackedStringArray = names_by_steps.get(steps_text, PackedStringArray())
		var item_name := content.get_display_name(upgrade.item_id)
		if hidden_item_ids.has(upgrade.item_id):
			item_name = texts.undiscovered_text
		if not names.has(item_name):
			names.append(item_name)
		names_by_steps[steps_text] = names
	for steps_text in names_by_steps:
		var entry := {"name": texts.separator.join(names_by_steps[steps_text]), "steps": steps_text}
		section.add(InfoLine.create(texts.upgrade_item_format.format(entry)))
	return [section]


static func _percent(fraction: float) -> String:
	return UpgradeStrengthTexts.format_number(roundf(fraction * 10000.0) / 100.0)
