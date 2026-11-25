class_name MasteryPoolConfig
extends Resource
## Alle Talentbäume des Spiels (PRD Feuerball-Talentbaum 4.5), je Fähigkeit höchstens einer. Erst
## gibt es nur den Feuerball. Die erste Wahl ist kostenlos, Umskillen
## kostet Gold (`respec_gold_cost`).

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
	return problems
