class_name SpecializationFixture
extends RefCounted
## Hilfen für die Tests der Meisterschaften und Sektor-Schwellen (PRD Berufungen und Passivbaum
## 5.4/5.5, Etappe 7): der echte Baum und der kürzeste Weg vom Start zu Knoten.

const REAL_PATH: String = "res://src/config/meta/passive_tree.tres"


static func load_config() -> PassiveTreeConfig:
	return load(REAL_PATH) as PassiveTreeConfig


## Die vergebenen Knoten nach dem kürzesten Weg vom Start zu jedem Knoten in `node_ids`
## (nacheinander).
static func path_to(tree: PassiveTree, node_ids: Array[String]) -> PackedStringArray:
	var allocated := PackedStringArray()
	for node_id in node_ids:
		if allocated.has(node_id):
			continue
		var plan := PassiveAllocation.plan_allocate_path(tree, allocated, node_id, 999)
		assert(plan.is_ok, "Weg zu %s: %s" % [node_id, plan.message])
		allocated = (plan as PassiveAllocationPlan).allocated_ids
	return allocated


## Eine Figur mit Regeln aus diesen Meisterschafts-Regeln (wie `GameState.get_character_rules`).
static func rules_of(parts: Array[PassiveRuleDef]) -> CharacterRules:
	return CharacterRules.create(parts)
