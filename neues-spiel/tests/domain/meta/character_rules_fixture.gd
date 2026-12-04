class_name CharacterRulesFixture
extends RefCounted
## Test-Hilfe für die Regeln der Figur (PRD Berufungen und Passivbaum 5.3): eine Regel nur für Tests
## (`MarkerRule`, ohne Wirkung) und der echte Inhalt, in dem der große Knoten von "glut" diese Regel
## trägt, dazu ein Spielstand, der den Weg zu ihm vergeben hat.

const RULE_NODE_ID: String = "glut:notable"


## Eine Regel ohne Wirkung; `problems` gibt `validate` zurück.
class MarkerRule:
	extends PassiveRuleDef
	var problems: Array[String] = []

	func validate() -> Array[String]:
		return problems


## Eine Kopie des Inhalts, in der der große Knoten von "glut" `rule` trägt (das Original bleibt).
static func content_with_rule(content: GameContent, rule: PassiveRuleDef) -> GameContent:
	var copy := content.duplicate() as GameContent
	var tree := content.passive_tree.duplicate() as PassiveTreeConfig
	tree.clusters = tree.clusters.duplicate()
	for index in tree.clusters.size():
		if tree.clusters[index].id != &"glut":
			continue
		var cluster := tree.clusters[index].duplicate() as PassiveClusterDef
		cluster.notable = cluster.notable.duplicate() as PassiveNodeBonus
		cluster.notable.description = "Testregel."
		cluster.notable.rules = [rule] as Array[PassiveRuleDef]
		tree.clusters[index] = cluster
	copy.passive_tree = tree
	return copy


## Ein neuer Charakter, der den Weg vom Start bis zum großen Knoten von "glut" vergeben hat.
static func save_with_rule_node(content: GameContent) -> SaveData:
	var tree := PassiveTree.build(content.passive_tree)
	var allocated := tree.path_to(PackedStringArray(), RULE_NODE_ID)
	var save_data := SaveData.create_new(content)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_kill_count(1000000).with_passive_nodes(allocated)
	)
