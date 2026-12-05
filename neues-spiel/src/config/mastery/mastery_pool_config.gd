class_name MasteryPoolConfig
extends Resource
## Alle Talentbäume des Spiels (PRD Feuerball-Talentbaum 4.5), je Zauber höchstens einer (PRD
## Talentbäume der Zauber 4): Jeder Baum gehört einem Zauber, der Start- oder gebundener Zauber sein
## kann (`DungeonAbility.START_SPELL_SOURCES`). Knoten-IDs sind im ganzen Pool einmalig, weil die
## Meisterkarten und `find_node` über alle Bäume suchen. Die erste Wahl ist kostenlos, Umskillen
## kostet Gold (`respec_gold_cost`, je Baum und Rang).

## Die Bäume in der Reihenfolge der Liste im Talente-Screen.
@export var trees: Array[AbilityMasteryTreeDef] = []
## Gold für jedes Umskillen eines Rangs, der schon eine wirksame Wahl hat (0 = kostenlos).
@export var respec_gold_cost: int = 0


## Der Baum dieser Fähigkeit, oder `null`, wenn sie keinen hat.
func get_tree(ability_id: StringName) -> AbilityMasteryTreeDef:
	for tree in trees:
		if tree != null and tree.ability_id == ability_id:
			return tree
	return null


## Der Knoten mit dieser ID in irgendeinem Baum, oder `null`.
func find_node(node_id: StringName) -> MasteryNodeDef:
	for tree in trees:
		if tree == null:
			continue
		for rank in tree.ranks:
			for option in rank.options:
				if option != null and option.id == node_id:
					return option
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_non_negative_problems("respec_gold_cost", respec_gold_cost)
	)
	var seen_abilities: Dictionary[StringName, bool] = {}
	var seen_node_ids: Dictionary[StringName, bool] = {}
	for tree_index in trees.size():
		var tree := trees[tree_index]
		if tree == null:
			problems.append("trees[%d] fehlt." % tree_index)
			continue
		for tree_problem in tree.validate():
			problems.append("trees[%d]: %s" % [tree_index, tree_problem])
		if seen_abilities.has(tree.ability_id):
			problems.append('trees: Fähigkeit "%s" hat mehrere Bäume.' % tree.ability_id)
		seen_abilities[tree.ability_id] = true
		if not DungeonAbility.START_SPELL_SOURCES.values().has(tree.ability_id):
			problems.append(
				(
					'trees[%d]: "%s" ist kein Zauber (keine Fertigkeits-Rune).'
					% [tree_index, tree.ability_id]
				)
			)
		problems.append_array(_find_foreign_node_problems(tree_index, seen_node_ids))
	return problems


## Knoten dieses Baums, deren ID schon ein Baum davor hat; merkt sich seine IDs.
func _find_foreign_node_problems(
	tree_index: int, seen_node_ids: Dictionary[StringName, bool]
) -> Array[String]:
	var problems: Array[String] = []
	var own_ids: Dictionary[StringName, bool] = {}
	for rank in trees[tree_index].ranks:
		if rank == null:
			continue
		for option in rank.options:
			if option == null or option.id.is_empty():
				continue
			if seen_node_ids.has(option.id):
				problems.append(
					(
						'trees[%d]: Knoten-ID "%s" gibt es schon in einem anderen Baum.'
						% [tree_index, option.id]
					)
				)
			own_ids[option.id] = true
	seen_node_ids.merge(own_ids)
	return problems
