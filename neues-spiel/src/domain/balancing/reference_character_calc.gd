class_name ReferenceCharacterCalc
extends RefCounted
## Endwerte, Spielerstärke und Aufteilung nach Quelle einer Referenzfigur (PRD Balancing-Leiter 10),
## ohne Spielstand: dieselben Rechnungen wie für die echte Figur (`CharacterStats`,
## `PassiveAllocation`, `PlayerPower`, `PowerBreakdown`). Reine Funktionen (Regel 5).


## Die Endwerte der Figur, wahlweise ohne Ausrüstung oder ohne Passivbaum (für die Aufteilung).
static func compute_stats(
	figure: ReferenceCharacterDef,
	content: GameContent,
	with_gear: bool = true,
	with_passive_tree: bool = true
) -> FinalStats:
	var grid: Array[GridItemEntry] = []
	var upgrades: Dictionary[String, int] = {}
	var qualities: Dictionary[String, int] = {}
	if with_gear:
		for gear_index in figure.gear.size():
			var gear_def := figure.gear[gear_index]
			var instance_id := "reference-%d" % gear_index
			grid.append(GridItemEntry.create(instance_id, gear_def.item_id, 0, 0, 0))
			upgrades[instance_id] = gear_def.upgrade_level
			qualities[instance_id] = gear_def.quality
	var passive_bonus: StatBlock = null
	var passive_percent: StatBlock = null
	if with_passive_tree:
		var tree := PassiveTree.build(content.passive_tree)
		passive_bonus = PassiveAllocation.compute_bonus(tree, figure.passive_nodes)
		passive_percent = PassiveAllocation.compute_percent_bonus(tree, figure.passive_nodes)
	return CharacterStats.compute_final_stats(
		grid, upgrades, content, qualities, passive_bonus, passive_percent
	)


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


## Die Spielerstärke der Figur (normiert wie im Spiel, mit Talenten und Schlüsselknoten).
static func compute_power(figure: ReferenceCharacterDef, content: GameContent) -> PlayerPowerResult:
	return PlayerPower.compute(
		compute_stats(figure, content),
		CharacterStats.compute_final_stats([], {}, content),
		content.dungeon.abilities.fireball,
		content.character_config,
		content.dungeon.power,
		get_talent_nodes(figure, content),
		get_passive_nodes(figure, content)
	)


## Woher die Stärke der Figur kommt (Ausrüstung, Passivbaum, Talente).
static func compute_breakdown(
	figure: ReferenceCharacterDef, content: GameContent
) -> PowerBreakdown:
	return PowerBreakdown.compute(
		compute_stats(figure, content, false, false),
		compute_stats(figure, content, true, false),
		compute_stats(figure, content),
		get_talent_nodes(figure, content),
		content.dungeon.abilities.fireball,
		content.character_config,
		content.dungeon.power,
		get_passive_nodes(figure, content)
	)
