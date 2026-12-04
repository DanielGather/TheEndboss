extends GutTest

# Neu (PRD Elemente und Zustände 6.2, Etappe 7): Talente, die nur mit Feuer wirken (Brand und
# Lauffeuer verstärken den Brand eines Feuerballs), sagen das selbst. Der Talente-Screen zeigt daran
# „wirkt nicht: dein Zauber ist nicht Feuer“, wenn eine Wechsel-Rune den Zauber umwandelt.

const TREE_PATH: String = "res://src/config/mastery/fireball_mastery.tres"


func _nodes_needing(element: Element.Kind) -> Array[String]:
	var names: Array[String] = []
	var tree := load(TREE_PATH) as AbilityMasteryTreeDef
	for rank in tree.ranks:
		for node in rank.options:
			if node.get_required_element() == element:
				names.append(node.display_name)
	return names


func test_only_burn_and_wildfire_need_fire() -> void:
	var names := _nodes_needing(Element.Kind.FIRE)
	names.sort()

	assert_eq(names, ["Brand", "Lauffeuer"] as Array[String])


func test_the_effects_say_which_element_they_need() -> void:
	assert_eq(BurnEffect.new().get_required_element(), Element.Kind.FIRE)
	assert_eq(SpreadingFireEffect.new().get_required_element(), Element.Kind.FIRE)
	assert_eq(DamageBonusEffect.new().get_required_element(), Element.Kind.NONE)


func test_the_hint_names_the_missing_element_only_when_the_spell_was_converted() -> void:
	var tree := load(TREE_PATH) as AbilityMasteryTreeDef
	var elements := load("res://src/config/combat/element_config.tres") as ElementConfig
	var ui_config := load("res://src/config/mastery/mastery_ui_config.tres") as MasteryUiConfig
	var burn_node: MasteryNodeDef = null
	for rank in tree.ranks:
		for node in rank.options:
			if node.display_name == "Brand":
				burn_node = node

	var frost_hint := TalentElementHint.describe(burn_node, Element.Kind.FROST, elements, ui_config)

	assert_eq(frost_hint, ui_config.element_mismatch_format.format({"element": "Feuer"}))
	assert_string_contains(frost_hint, "Feuer")
	assert_eq(TalentElementHint.describe(burn_node, Element.Kind.NONE, elements, ui_config), "")
	assert_eq(TalentElementHint.describe(burn_node, Element.Kind.FIRE, elements, ui_config), "")
