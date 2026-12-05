class_name TalentInfoBuilder
extends RefCounted
## Die Seite „Talente“ des Regeln-Fensters und der Enzyklopädie (Regel 12, PRD Talentbäume der
## Zauber 9): wie Talente funktionieren, dann je Zauber mit Baum ein Abschnitt mit jedem Rang
## (Schwelle) und seinen Optionen. Der Baum eines Zaubers, dessen Fertigkeits-Rune der Spieler nie
## hatte, steht an seinem Platz verdeckt („???“), ebenso seine Meisterkarten auf der Seite der
## Upgrades (`is_hidden_card`). Reine Funktionen (Regel 5), Texte aus `DungeonInfoUiConfig`.


## Die Abschnitte der Seite; die Bäume der Zauber `hidden_ids` verdeckt.
static func build(
	mastery: MasteryPoolConfig, texts: DungeonInfoUiConfig, hidden_ids: Array[StringName] = []
) -> Array[InfoSection]:
	var intro := InfoSection.create(texts.talents_heading, InfoSection.Category.TALENTS)
	intro.add(
		InfoLine.create(
			texts.talents_intro_text.format(
				{"gold": GermanNumberFormat.format_whole_number(mastery.respec_gold_cost)}
			)
		)
	)
	var sections: Array[InfoSection] = [intro]
	for tree in mastery.trees:
		if hidden_ids.has(tree.ability_id):
			var hidden := InfoSection.create(
				texts.talent_tree_hidden_heading, InfoSection.Category.TALENTS
			)
			hidden.add(InfoLine.create(texts.talent_tree_hidden_text))
			sections.append(hidden)
			continue
		sections.append(_build_tree(tree, texts))
	return sections


## Verlangt diese Karte Talente aus einem verdeckten Baum (Meisterkarte)?
static func is_hidden_card(
	option: AbilityUpgradeOption, mastery: MasteryPoolConfig, hidden_ids: Array[StringName]
) -> bool:
	for ability_id in hidden_ids:
		var tree := mastery.get_tree(ability_id)
		if tree == null:
			continue
		for rank in tree.ranks:
			for node in rank.options:
				if option.required_mastery_nodes.has(node.id):
					return true
	return false


static func _build_tree(tree: AbilityMasteryTreeDef, texts: DungeonInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(
		texts.talent_tree_heading_format.format({"name": tree.display_name}),
		InfoSection.Category.TALENTS
	)
	for rank_index in tree.ranks.size():
		var rank := tree.ranks[rank_index]
		var rank_text := (
			texts
			. talent_rank_format
			. format(
				{
					"rank": rank_index + 1,
					"kills": GermanNumberFormat.format_whole_number(rank.required_kills),
				}
			)
		)
		section.add(InfoLine.create(rank_text, InfoLine.Tone.BETTER))
		for option in rank.options:
			section.add(
				InfoLine.create(
					texts.talent_option_format.format(
						{"name": option.display_name, "description": option.description}
					)
				)
			)
	return section
