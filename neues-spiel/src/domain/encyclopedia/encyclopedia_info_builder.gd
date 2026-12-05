class_name EncyclopediaInfoBuilder
extends RefCounted
## Die Seiten, die es nur in der Enzyklopädie gibt: Erste Schritte und Steuerung, Charakterwerte,
## Handwerk (`CraftingInfoBuilder`), Inventar und die Knoten des Passivbaums. Texte aus der
## `EncyclopediaInfoConfig`, Zahlen aus den Configs des Spiels. Reine Funktion (Regel 5).


## `key_texts`: Aktion der Tastenbelegung -> Name der Taste. `hidden_item_ids`: noch nicht gefundene
## Ausrüstung, ihr Name bleibt verdeckt.
static func build(
	content: GameContent,
	texts: EncyclopediaInfoConfig,
	key_texts: Dictionary[StringName, String],
	hidden_item_ids: PackedStringArray = PackedStringArray()
) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	sections.append_array(_build_first_steps(texts, key_texts))
	sections.append_array(_build_stats(content, texts))
	sections.append_array(CraftingInfoBuilder.build(content, texts, hidden_item_ids))
	sections.append_array(_build_inventory(content, texts))
	sections.append_array(_build_passive_nodes(content.passive_tree, texts))
	return sections


## Zahlen als Aufzählung mit Tausenderpunkten.
static func join_numbers(numbers: Array[int], texts: EncyclopediaInfoConfig) -> String:
	var parts := PackedStringArray()
	for number in numbers:
		parts.append(GermanNumberFormat.format_whole_number(number))
	return texts.separator.join(parts)


static func _build_first_steps(
	texts: EncyclopediaInfoConfig, key_texts: Dictionary[StringName, String]
) -> Array[InfoSection]:
	var category := InfoSection.Category.FIRST_STEPS
	var controls := _create_list(texts.controls_heading, category, texts.controls_lines)
	for action in texts.controls:
		if not key_texts.has(action):
			continue
		var values := {"key": key_texts[action], "text": texts.controls[action]}
		controls.add(
			InfoLine.create(texts.control_format.format(values)).with_key(
				key_texts[action], texts.controls[action]
			)
		)
	return [_create_list(texts.first_steps_heading, category, texts.first_steps_lines), controls]


static func _build_stats(content: GameContent, texts: EncyclopediaInfoConfig) -> Array[InfoSection]:
	var category := InfoSection.Category.CHARACTER_STATS
	var stats := InfoSection.create(texts.stats_heading, category)
	for definition in Stats.get_definitions():
		var stat_range := content.character_config.get_range(definition.key)
		var cap := ""
		if is_finite(stat_range.max_value):
			cap = texts.stat_cap_format.format(
				{"max": _format_stat(definition, stat_range.max_value)}
			)
		var values := {
			"stat": definition.label,
			"description": definition.description,
			"base": _format_stat(definition, stat_range.default_value),
			"cap": cap,
		}
		stats.add(InfoLine.create(texts.stat_format.format(values)))
	var tree := content.passive_tree
	var level := InfoSection.create(texts.level_heading, category)
	var level_values := {
		"xp": UpgradeStrengthTexts.format_number(tree.xp_per_kill),
		"points": str(tree.points_per_level),
		"max": str(tree.max_level),
	}
	var level_format := CountText.pick(
		tree.points_per_level, texts.level_one_format, texts.level_format
	)
	level.add(InfoLine.create(level_format.format(level_values)))
	level.add(
		InfoLine.create(
			texts.level_xp_format.format({"list": join_numbers(tree.xp_per_level, texts)})
		)
	)
	var sections: Array[InfoSection] = [
		stats, _create_list(texts.stat_rules_heading, category, texts.stat_rules_lines), level
	]
	# Die Barriere als zweite Schicht vor dem Leben (PRD Barriere/Schwarzglut/Verderben 7).
	var barrier := CorruptionInfoBuilder.build_barrier(content, category)
	if barrier != null:
		sections.append(barrier)
	return sections


static func _format_stat(definition: StatDefinition, value: float) -> String:
	return Stats.format_stat_value(definition.format, value).replace(".", ",")


static func _build_inventory(
	content: GameContent, texts: EncyclopediaInfoConfig
) -> Array[InfoSection]:
	var category := InfoSection.Category.INVENTORY
	var grid := content.inventory_grid_config
	var rules := InfoSection.create(texts.inventory_heading, category)
	var sizes := {
		"active": _size(grid.active_grid_size, texts),
		"storage": _size(grid.storage_grid_size, texts),
	}
	for line in texts.inventory_lines:
		rules.add(InfoLine.create(line.format(sizes)))
	var bags := InfoSection.create(texts.bags_heading, category)
	var stations := InfoSection.create(texts.stations_heading, category)
	var names_by_stack: Dictionary[int, PackedStringArray] = {}
	for item in content.items:
		if item is BagItemDef:
			var bag_values := {
				"name": item.display_name,
				"size": _size((item as BagItemDef).container_def.size, texts),
				"description": item.description,
			}
			bags.add(InfoLine.create(texts.bag_format.format(bag_values)))
		elif item is StationItemDef:
			var station_values := {"name": item.display_name, "description": item.description}
			stations.add(InfoLine.create(texts.station_format.format(station_values)))
		elif item is StackableItemDef:
			var stack_max := (item as StackableItemDef).stack_max
			var names: PackedStringArray = names_by_stack.get(stack_max, PackedStringArray())
			names.append(item.display_name)
			names_by_stack[stack_max] = names
	var stacks := InfoSection.create(texts.stacks_heading, category)
	for stack_max in names_by_stack:
		var stack_values := {
			"count": str(stack_max), "names": texts.separator.join(names_by_stack[stack_max])
		}
		stacks.add(InfoLine.create(texts.stack_format.format(stack_values)))
	return [rules, bags, stations, stacks]


## Je Cluster des Baums ein Abschnitt: kleine Knoten (alle Varianten), großer Knoten und der
## Schlüsselknoten dahinter.
static func _build_passive_nodes(
	config: PassiveTreeConfig, texts: EncyclopediaInfoConfig
) -> Array[InfoSection]:
	var category := InfoSection.Category.PASSIVE_NODES
	var sections: Array[InfoSection] = [
		_create_list(texts.tree_heading, category, texts.tree_lines)
	]
	var nodes := PassiveTree.build(config).get_nodes()
	for cluster in config.clusters:
		var section := InfoSection.create(cluster.notable_name, category)
		var small_count := 0
		var small_bonuses := PackedStringArray()
		var big_lines: Array[InfoLine] = []
		for node in nodes:
			if node.cluster_id != cluster.id:
				continue
			if node.kind == PassiveNode.Kind.SMALL:
				small_count += 1
				var small_bonus := _describe_bonus(node, texts)
				if not small_bonuses.has(small_bonus):
					small_bonuses.append(small_bonus)
			else:
				big_lines.append(
					InfoLine.create(_describe_big_node(node, texts)).with_swatch(cluster.color)
				)
		var values := {
			"count": str(small_count), "bonus": texts.small_variants_separator.join(small_bonuses)
		}
		var small_format := CountText.pick(
			small_count, texts.small_nodes_one_format, texts.small_nodes_format
		)
		section.add(InfoLine.create(small_format.format(values)))
		for line in big_lines:
			section.add(line)
		sections.append(section)
	return sections


static func _describe_big_node(node: PassiveNode, texts: EncyclopediaInfoConfig) -> String:
	var bonus := _describe_bonus(node, texts)
	var values := {"name": node.display_name, "description": node.description, "bonus": bonus}
	if node.kind == PassiveNode.Kind.NOTABLE:
		return texts.notable_format.format(values)
	if not bonus.is_empty():
		values["bonus"] = texts.keystone_bonus_format.format({"bonus": bonus})
	return texts.keystone_format.format(values)


static func _describe_bonus(node: PassiveNode, texts: EncyclopediaInfoConfig) -> String:
	var lines := PassiveBonusText.build_lines(node.stats, node.percent_stats, texts.bonus_format)
	# Was ein Knoten über Effekte gibt, steht in seiner Beschreibung (beim Schlüsselknoten nennt die
	# Zeile sie schon selbst).
	if node.kind != PassiveNode.Kind.KEYSTONE and not node.description.is_empty():
		lines.append(node.description)
	return texts.separator.join(PackedStringArray(lines)).replace(".", ",")


static func _size(size: Vector2i, texts: EncyclopediaInfoConfig) -> String:
	return texts.size_format.format({"width": str(size.x), "height": str(size.y)})


static func _create_list(
	heading: String, category: InfoSection.Category, lines: Array[String]
) -> InfoSection:
	var section := InfoSection.create(heading, category)
	for line in lines:
		section.add(InfoLine.create(line))
	return section
