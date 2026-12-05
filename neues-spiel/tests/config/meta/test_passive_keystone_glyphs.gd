extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.9, Etappe 8): Jeder Schlüsselknoten bekommt ein eigenes
# gezeichnetes Zeichen. Es steht in der Config (`PassiveKeystoneDef.glyph`) und kommt über den Baum
# an den Knoten.

const REAL_PATH: String = "res://src/config/meta/passive_tree.tres"


func test_every_keystone_has_its_own_glyph() -> void:
	var config := load(REAL_PATH) as PassiveTreeConfig
	var seen: Dictionary[PassiveKeystoneDef.Glyph, StringName] = {}

	for keystone in config.keystones:
		assert_ne(keystone.glyph, PassiveKeystoneDef.Glyph.NONE, String(keystone.id))
		assert_false(
			seen.has(keystone.glyph), "%s wie %s" % [keystone.id, seen.get(keystone.glyph)]
		)
		seen[keystone.glyph] = keystone.id
	assert_eq(seen.size(), 18)


func test_the_tree_carries_the_glyph_to_the_keystone_node() -> void:
	var config := load(REAL_PATH) as PassiveTreeConfig
	var tree := PassiveTree.build(config)

	var node := tree.find_node("keystone:geisterhaut")

	assert_eq(node.glyph, PassiveKeystoneDef.Glyph.GHOST)
	assert_eq(tree.find_node("glut:notable").glyph, PassiveKeystoneDef.Glyph.NONE)


func test_a_keystone_without_glyph_is_invalid() -> void:
	var keystone := (
		(load(REAL_PATH) as PassiveTreeConfig).keystones[0].duplicate() as PassiveKeystoneDef
	)
	keystone.glyph = PassiveKeystoneDef.Glyph.NONE

	assert_true(str(keystone.validate()).contains("glyph"))
