extends UiStateTestCase

# Neu (PRD Berufungen und Passivbaum 5.3, Etappe 1): `GameState` sammelt die Regeln der vergebenen
# Knoten in einem `CharacterRules`; ohne Spiel oder ohne Regel-Knoten ist es leer.


func test_without_a_game_there_are_no_rules() -> void:
	assert_true(GameState.get_character_rules().is_empty())


func test_a_new_character_has_no_rules() -> void:
	start_game_with(SaveData.create_new(game_content))

	assert_true(GameState.get_character_rules().is_empty())


func test_the_rule_of_an_allocated_node_is_collected() -> void:
	var rule := CharacterRulesFixture.MarkerRule.new()
	var content := CharacterRulesFixture.content_with_rule(game_content, rule)
	GameState.setup(content, SaveService)
	start_game_with(CharacterRulesFixture.save_with_rule_node(content))

	assert_eq(GameState.get_character_rules().get_rules(), [rule] as Array[PassiveRuleDef])


func test_a_rule_of_a_node_that_is_not_allocated_does_not_count() -> void:
	var content := CharacterRulesFixture.content_with_rule(
		game_content, CharacterRulesFixture.MarkerRule.new()
	)
	GameState.setup(content, SaveService)
	start_game_with(SaveData.create_new(content))

	assert_true(GameState.get_character_rules().is_empty())
