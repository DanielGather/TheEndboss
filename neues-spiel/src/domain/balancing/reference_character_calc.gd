class_name ReferenceCharacterCalc
extends RefCounted
## Endwerte, Spielerstärke und Aufteilung nach Quelle einer Referenzfigur (PRD Balancing-Leiter 10),
## ohne Spielstand: dieselben Rechnungen wie für die echte Figur (`CharacterStats`,
## `PassiveAllocation`, `PlayerPower`, `PowerBreakdown`). Reine Funktionen (Regel 5).


## Die Endwerte der Figur, wahlweise ohne Ausrüstung, ohne Passivbaum oder ohne den Lebenspreis
## ihres Stabs (für die Aufteilung). `known_tree` erspart das Bauen des Baums, wenn der Aufrufer
## ihn schon hat (die Suche nach der stärksten Belegung rechnet tausende Male).
static func compute_stats(
	figure: ReferenceCharacterDef,
	content: GameContent,
	with_gear: bool = true,
	with_passive_tree: bool = true,
	with_staff: bool = true,
	known_tree: PassiveTree = null
) -> FinalStats:
	var grid: Array[GridItemEntry] = []
	var gear := GearAffixStore.create_empty()
	var qualities: Dictionary[String, int] = {}
	var frame_types: Dictionary[String, String] = {}
	if with_gear:
		grid = build_grid(figure)
		for gear_index in figure.gear.size():
			var instance_id := "reference-%d" % gear_index
			qualities[instance_id] = figure.gear[gear_index].quality
			var item_affixes := figure.gear[gear_index].build_affixes()
			if item_affixes != null:
				gear = gear.with_piece(instance_id, item_affixes)
		for frame_index in figure.frames.size():
			frame_types["reference-frame-%d" % frame_index] = figure.frames[frame_index].type_id
	var passive_bonus: StatBlock = null
	var passive_percent: StatBlock = null
	if with_passive_tree:
		var tree := known_tree if known_tree != null else PassiveTree.build(content.passive_tree)
		passive_bonus = PassiveAllocation.compute_bonus(tree, figure.passive_nodes)
		passive_percent = PassiveAllocation.compute_percent_bonus(tree, figure.passive_nodes)
	var loadout := get_staff_loadout(figure, content) if with_staff else null
	if loadout != null:
		passive_percent = loadout.with_percent_stats(passive_percent)
	return CharacterStats.compute_final_stats(
		grid,
		content,
		qualities,
		passive_bonus,
		passive_percent,
		frame_types,
		0,
		content.get_item(figure.staff_item_id) as StaffItemDef if with_staff else null,
		gear,
		figure.staff_quality as ItemQuality.Tier
	)


## Das aktive Raster der Figur: ihre Teile und Rahmen an ihrer Lage (Rahmen zählen zur Ausrüstung).
static func build_grid(figure: ReferenceCharacterDef) -> Array[GridItemEntry]:
	var grid: Array[GridItemEntry] = []
	for gear_index in figure.gear.size():
		var gear_def := figure.gear[gear_index]
		grid.append(
			GridItemEntry.create(
				"reference-%d" % gear_index,
				gear_def.item_id,
				gear_def.column,
				gear_def.row,
				gear_def.rotation_quarter_turns
			)
		)
	for frame_index in figure.frames.size():
		var frame_def := figure.frames[frame_index]
		grid.append(
			GridItemEntry.create(
				"reference-frame-%d" % frame_index,
				frame_def.item_id,
				frame_def.column,
				frame_def.row,
				frame_def.rotation_quarter_turns
			)
		)
	return grid


## Die gewählten Talent-Knoten der Figur (unbekannte IDs fehlen; `GameContent` meldet sie).
static func get_talent_nodes(
	figure: ReferenceCharacterDef, content: GameContent
) -> Array[MasteryNodeDef]:
	var nodes: Array[MasteryNodeDef] = []
	for node_id in figure.talent_node_ids:
		var node := content.mastery.find_node(node_id)
		if node != null:
			nodes.append(node)
	return nodes


## Die vergebenen Knoten des Passivbaums der Figur (unbekannte fehlen; `GameContent` meldet sie).
static func get_passive_nodes(
	figure: ReferenceCharacterDef, content: GameContent
) -> Array[PassiveNode]:
	return PassiveAllocation.find_nodes(
		PassiveTree.build(content.passive_tree), figure.passive_nodes
	)


## Der Aufbau des Stabs der Figur mit ihren Runen (PRD Stäbe/Runen/Passivbaum 9.3); `null`, wenn
## sie keinen Stab trägt oder er sich nicht aufbauen lässt (das meldet `GameContent`).
static func get_staff_loadout(figure: ReferenceCharacterDef, content: GameContent) -> StaffLoadout:
	var staff := content.get_item(figure.staff_item_id) as StaffItemDef
	if staff == null or content.staff_config == null:
		return null
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in figure.support_runes.size():
		var rune := figure.support_runes[slot_index]
		if rune != null and rune.level >= 1:
			supports[slot_index] = SocketedRune.create(rune.rune_id, rune.level)
	var skill_rune_id := figure.skill_rune_id
	if String(skill_rune_id).is_empty():
		skill_rune_id = content.staff_config.starter_skill_rune_id
	return (
		StaffLoadout.build(
			staff,
			figure.staff_quality as ItemQuality.Tier,
			StaffRuneSet.create(skill_rune_id, supports),
			content
		)
		as StaffLoadout
	)


## Der Rohwert der Stärke der Figur mit diesen Knoten statt ihrer eigenen (für die Suche nach der
## stärksten Belegung, `PassiveBuildSearch`): nicht normiert, aber vergleichbar.
static func measure_with_nodes(
	figure: ReferenceCharacterDef,
	content: GameContent,
	tree: PassiveTree,
	node_ids: PackedStringArray
) -> float:
	var own_nodes := figure.passive_nodes
	figure.passive_nodes = node_ids
	var stats := compute_stats(figure, content, true, true, true, tree)
	figure.passive_nodes = own_nodes
	return PlayerPower.measure_raw(
		stats,
		content.dungeon.abilities.fireball,
		content.character_config,
		content.dungeon.power,
		[] as Array[MasteryNodeDef],
		PassiveAllocation.find_nodes(tree, node_ids),
		get_staff_loadout(figure, content)
	)


## Die Spielerstärke der Figur (normiert wie im Spiel, mit Talenten, Schlüsselknoten, Stab und
## Runen).
static func compute_power(figure: ReferenceCharacterDef, content: GameContent) -> PlayerPowerResult:
	return PlayerPower.compute(
		compute_stats(figure, content),
		CharacterStats.compute_final_stats([], content),
		content.dungeon.abilities.fireball,
		content.character_config,
		content.dungeon.power,
		get_talent_nodes(figure, content),
		get_passive_nodes(figure, content),
		get_staff_loadout(figure, content)
	)


## Woher die Stärke der Figur kommt (Ausrüstung, Passivbaum, Talente, Stab und Runen).
static func compute_breakdown(
	figure: ReferenceCharacterDef, content: GameContent
) -> PowerBreakdown:
	return PowerBreakdown.compute(
		compute_stats(figure, content, false, false, false),
		compute_stats(figure, content, true, false, false),
		compute_stats(figure, content, true, true, false),
		get_talent_nodes(figure, content),
		content.dungeon.abilities.fireball,
		content.character_config,
		content.dungeon.power,
		get_passive_nodes(figure, content),
		get_staff_loadout(figure, content),
		compute_stats(figure, content)
	)
