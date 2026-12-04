extends ArenaCombatTestCase

# Neu (PRD Berufungen und Passivbaum 5.3, Etappe 1): Der Boss-Kampf bekommt die Regeln der Figur zu
# Beginn von `GameState`. Noch wirkt keine Regel; leere Regeln ändern nichts (alle alten Tests).


func test_a_fight_without_rule_nodes_has_empty_rules() -> void:
	var arena := build_arena()

	assert_true(arena._character_rules.is_empty())


func test_the_fight_gets_the_rules_of_the_allocated_nodes() -> void:
	var rule := CharacterRulesFixture.MarkerRule.new()
	var content := CharacterRulesFixture.content_with_rule(game_content, rule)
	GameState.setup(content, SaveService)
	start_game_with(CharacterRulesFixture.save_with_rule_node(content))

	var arena := build_arena()

	assert_eq(arena._character_rules.get_rules(), [rule] as Array[PassiveRuleDef])
