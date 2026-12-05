class_name MasteryFixture
extends RefCounted
## Test-Hilfe der Talentbäume: ein kleiner Baum für den Feuerball. Rang 1 ab 200 Kills (a mit
## +10 % Schaden oder b mit +20 %), Rang 2 ab 1000 (nur c mit +30 %, wird automatisch gewählt).


static func build_tree() -> AbilityMasteryTreeDef:
	var first_rank := MasteryRankDef.new()
	first_rank.required_kills = 200
	first_rank.options = [build_node(&"a", 10.0), build_node(&"b", 20.0)] as Array[MasteryNodeDef]
	var second_rank := MasteryRankDef.new()
	second_rank.required_kills = 1000
	second_rank.options = [build_node(&"c", 30.0)] as Array[MasteryNodeDef]
	var tree := AbilityMasteryTreeDef.new()
	tree.ability_id = &"fireball"
	tree.ranks = [first_rank, second_rank] as Array[MasteryRankDef]
	return tree


## Derselbe kleine Baum für einen anderen Zauber; die Knoten-IDs tragen `prefix` davor.
static func build_tree_for(ability_id: StringName, prefix: String) -> AbilityMasteryTreeDef:
	var tree := build_tree()
	tree.ability_id = ability_id
	for rank in tree.ranks:
		for option in rank.options:
			option.id = StringName(prefix + String(option.id))
	return tree


static func build_node(node_id: StringName, percent: float) -> MasteryNodeDef:
	var node := MasteryNodeDef.new()
	node.id = node_id
	var effect := DamageBonusEffect.new()
	effect.percent = percent
	node.effects = [effect] as Array[AbilityUpgradeEffect]
	return node


## Der Fortschritt des Feuerballs mit diesen Kills und dieser Wahl je Rang.
static func progress(kills: int, chosen: Array[int] = []) -> AbilityMasteryProgress:
	return AbilityMasteryProgress.create(&"fireball", kills, chosen)
