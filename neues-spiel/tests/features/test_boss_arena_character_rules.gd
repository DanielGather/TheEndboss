extends ArenaCombatTestCase

# Neu (PRD Berufungen und Passivbaum 5.3, Etappe 1): Der Boss-Kampf bekommt die Regeln der Figur zu
# Beginn von `GameState`. Noch wirkt keine Regel; leere Regeln ändern nichts (alle alten Tests).

## Stamm und Ast B des Blutmagiers bis Überfluss.
const BLOOD_MAGE_B: Array[String] = [
	"dickes_blut", "durst", "blutschild", "gerinnung", "ueberfluss"
]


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


# Etappe 3: Dieselbe Instanz geht an das Leben der Figur und an die Zustände der Arena.
func test_the_life_and_the_conditions_get_the_same_rules() -> void:
	start_game_with(VocationFixture.save_with_vocation(game_content, &"blutmagier", BLOOD_MAGE_B))

	var arena := build_arena()

	var vitals := arena.get_player_vitals()
	assert_eq(vitals.get_rules(), arena._character_rules)
	assert_eq(arena._conditions._rule_effects._rules, arena._character_rules)
	assert_almost_eq(vitals.max_barrier, maxf(vitals.max_hp * 0.3, 10.0), 0.001, "Überfluss")
