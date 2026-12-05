extends GutTest

# Neu (PRD Talentbäume der Zauber 4, Etappe 1): mehrere Bäume im Pool. Die Meisterkarten und der
# Talente-Screen suchen Knoten über alle Bäume (`find_node`), deshalb ist jede ID im ganzen Pool
# einmalig; jeder Baum gehört einem Zauber (der Quelle seiner Treffer). Als zweiter Baum dient eine
# tiefe Kopie des Feuerball-Baums.

const FIREBALL_TREE_PATH: String = "res://src/config/mastery/fireball_mastery.tres"


func _fireball_tree() -> AbilityMasteryTreeDef:
	return load(FIREBALL_TREE_PATH) as AbilityMasteryTreeDef


## Eine Kopie des Feuerball-Baums für `ability_id`; die Knoten-IDs tragen `prefix` davor.
func _copy_for(ability_id: StringName, prefix: String) -> AbilityMasteryTreeDef:
	var tree := (
		_fireball_tree().duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as AbilityMasteryTreeDef
	)
	tree.ability_id = ability_id
	for rank in tree.ranks:
		for option in rank.options:
			option.id = StringName(prefix + String(option.id))
			var renamed: Array[StringName] = []
			for required_id in option.required_node_ids:
				renamed.append(StringName(prefix + String(required_id)))
			option.required_node_ids = renamed
	return tree


func _pool(trees: Array[AbilityMasteryTreeDef]) -> MasteryPoolConfig:
	var pool := MasteryPoolConfig.new()
	pool.trees = trees
	return pool


func test_the_pool_holds_one_tree_per_spell() -> void:
	var chain := _copy_for(AbilityHit.SOURCE_CHAIN_LIGHTNING, "chain_")
	var pool := _pool([_fireball_tree(), chain] as Array[AbilityMasteryTreeDef])

	assert_eq(pool.validate(), [] as Array[String])
	assert_same(pool.get_tree(&"chain_lightning"), chain)
	assert_same(pool.find_node(&"chain_fireball_glutkraft"), chain.ranks[0].options[0])
	assert_same(pool.find_node(&"fireball_glutkraft"), pool.trees[0].ranks[0].options[0])


func test_node_ids_are_unique_across_all_trees_of_the_pool() -> void:
	var pulse := _copy_for(AbilityHit.SOURCE_PULSE, "")
	var pool := _pool([_fireball_tree(), pulse] as Array[AbilityMasteryTreeDef])

	assert_true(
		pool.validate().has(
			'trees[1]: Knoten-ID "fireball_glutkraft" gibt es schon in einem anderen Baum.'
		)
	)


func test_a_tree_belongs_to_a_spell() -> void:
	var pool := _pool([_copy_for(&"firewave", "wave_")] as Array[AbilityMasteryTreeDef])

	assert_eq(
		pool.validate(),
		['trees[0]: "firewave" ist kein Zauber (keine Fertigkeits-Rune).'] as Array[String]
	)
