extends GameStateTestCase

# Neu (PRD Berufungen und Passivbaum 4.1, Etappe 2): Berufungen über den `GameState`: gesperrt bis
# zum ersten Sieg über den Deathknight, Punkte aus den geschafften Boss-Stufen (höchstens 6), die
# erste Wahl kostenlos, der Wechsel kostet 3 Schwarzglut aus dem Besitz und lässt die Punkte. Die
# Regeln vergebener Knoten kommen in `get_character_rules`. Die echten Berufungen aus
# `vocation_catalog.tres`; ihre Knoten wirken erst ab Etappe 3.

## Deathknight Stufe 1 und Warlock Stufe 2: 3 Punkte.
const THREE_POINTS: Dictionary[String, int] = {"deathknight": 1, "warlock": 2}


## Ein neuer Charakter mit so viel Schwarzglut und diesen geschafften Stufen.
func _character(black_ember: int, tiers: Dictionary[String, int] = THREE_POINTS) -> SaveData:
	var inventory: Dictionary[String, int] = {}
	if black_ember > 0:
		inventory["black_ember"] = black_ember
	return character_with_inventory(inventory).with_boss_records(VocationFixture.records(tiers))


## Dieser Charakter hat schon diese Berufung mit diesen Knoten.
func _with_vocation(
	save_data: SaveData, vocation_id: StringName, node_ids: Array[String] = []
) -> SaveData:
	return save_data.with_meta_progression(
		save_data.meta_progression.with_vocation(
			VocationState.create(vocation_id, PackedStringArray(node_ids))
		)
	)


func test_without_a_game_nothing_is_chosen() -> void:
	assert_eq(game_state.choose_vocation(&"pyromant").code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_false(game_state.is_vocation_unlocked())
	assert_null(game_state.get_vocation())
	assert_eq(game_state.get_available_vocation_points(), 0)


func test_before_the_first_deathknight_victory_the_vocations_are_locked() -> void:
	start_with(_character(0, {"warlock": 4}))
	var before := game_state.save_data

	assert_false(game_state.is_vocation_unlocked())
	assert_rejected_without_effect(
		game_state.choose_vocation(&"pyromant"), ErrorCodes.VOCATION_LOCKED, before
	)


func test_choosing_and_allocating_are_saved() -> void:
	start_with(_character(0))

	assert_true(game_state.is_vocation_unlocked())
	assert_eq(game_state.get_available_vocation_points(), 3)
	var chosen := game_state.choose_vocation(&"pyromant")
	assert_true(chosen.is_ok, chosen.message)
	var allocated := game_state.allocate_vocation_node(&"zuendfunke")

	assert_true(allocated.is_ok, allocated.message)
	assert_eq(game_state.get_vocation().id, &"pyromant")
	assert_eq(game_state.get_allocated_vocation_nodes(), PackedStringArray(["zuendfunke"]))
	assert_eq(game_state.get_available_vocation_points(), 2)
	assert_eq(repository.saved_documents.size(), 2)
	assert_signal_emitted(game_state, "meta_progression_changed")


func test_refunding_frees_the_point() -> void:
	start_with(_with_vocation(_character(0), &"pyromant", ["zuendfunke", "heisse_hand"]))

	var outcome := game_state.refund_vocation_node(&"heisse_hand")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.get_allocated_vocation_nodes(), PackedStringArray(["zuendfunke"]))
	assert_eq(game_state.get_available_vocation_points(), 2)
	assert_saved_once()


func test_a_change_costs_three_black_ember_and_keeps_the_points() -> void:
	start_with(_with_vocation(_character(4), &"pyromant", ["zuendfunke", "heisse_hand"]))

	var outcome := game_state.change_vocation(&"sturmrufer")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.get_vocation().id, &"sturmrufer")
	assert_eq(game_state.get_allocated_vocation_nodes(), PackedStringArray())
	assert_eq(game_state.get_available_vocation_points(), 3)
	assert_eq(game_state.save_data.holdings.count_of("black_ember"), 1)
	assert_saved_once()


func test_a_change_without_enough_black_ember_changes_nothing() -> void:
	start_with(_with_vocation(_character(2), &"pyromant", ["zuendfunke"]))
	var before := game_state.save_data

	assert_rejected_without_effect(
		game_state.change_vocation(&"blutmagier"), ErrorCodes.VOCATION_CHANGE_NO_CURRENCY, before
	)


func test_a_change_to_the_same_vocation_costs_nothing() -> void:
	start_with(_with_vocation(_character(5), &"pyromant"))
	var before := game_state.save_data

	assert_rejected_without_effect(
		game_state.change_vocation(&"pyromant"), ErrorCodes.VOCATION_ALREADY_CHOSEN, before
	)


func test_lost_points_shorten_the_allocation_from_the_end() -> void:
	start_with(
		_with_vocation(
			_character(0, {"deathknight": 1, "warlock": 1}),
			&"pyromant",
			["zuendfunke", "heisse_hand", "trockenes_holz"]
		)
	)

	assert_eq(
		game_state.get_allocated_vocation_nodes(), PackedStringArray(["zuendfunke", "heisse_hand"])
	)
	assert_eq(game_state.get_available_vocation_points(), 0)
	assert_eq(game_state.get_vocation().id, &"pyromant", "die Wahl bleibt")


func test_the_vocation_survives_new_kills() -> void:
	start_with(_with_vocation(_character(0), &"pyromant", ["zuendfunke"]))

	game_state.debug_add_total_kills(250)

	assert_eq(game_state.get_vocation().id, &"pyromant")
	assert_eq(game_state.get_allocated_vocation_nodes(), PackedStringArray(["zuendfunke"]))


func test_the_restart_keeping_records_clears_the_vocation() -> void:
	start_with(_with_vocation(_character(0), &"pyromant", ["zuendfunke"]))

	game_state.restart_keeping_records()

	assert_null(game_state.get_vocation())
	assert_false(game_state.is_vocation_unlocked())
	assert_eq(game_state.get_available_vocation_points(), 0)


func test_the_rules_of_allocated_vocation_nodes_come_after_the_tree() -> void:
	var tree_rule := CharacterRulesFixture.MarkerRule.new()
	var vocation_rule := CharacterRulesFixture.MarkerRule.new()
	var content := CharacterRulesFixture.content_with_rule(game_content, tree_rule)
	content = _content_with_vocation_rule(content, &"zuendfunke", vocation_rule)
	game_state.setup(content, save_service)
	var save_data := CharacterRulesFixture.save_with_rule_node(content).with_boss_records(
		VocationFixture.records(THREE_POINTS)
	)
	start_with(_with_vocation(save_data, &"pyromant", ["zuendfunke"]))

	assert_eq(
		game_state.get_character_rules().get_rules(),
		[tree_rule, vocation_rule] as Array[PassiveRuleDef]
	)


func test_a_rule_of_a_vocation_node_that_is_not_allocated_does_not_count() -> void:
	var content := _content_with_vocation_rule(
		game_content, &"zuendfunke", CharacterRulesFixture.MarkerRule.new()
	)
	game_state.setup(content, save_service)
	start_with(_with_vocation(_character(0), &"pyromant"))

	assert_true(game_state.get_character_rules().is_empty())


## Eine Kopie des Inhalts, in der dieser Knoten des Pyromanten `rule` trägt (das Original bleibt).
func _content_with_vocation_rule(
	content: GameContent, node_id: StringName, rule: PassiveRuleDef
) -> GameContent:
	var copy := content.duplicate() as GameContent
	var meta := content.meta_progression.duplicate() as MetaProgressionConfig
	var catalog := meta.vocations.duplicate() as VocationCatalog
	catalog.vocations = catalog.vocations.duplicate()
	var index := catalog.vocations.find(catalog.find_vocation(&"pyromant"))
	var vocation := catalog.vocations[index].duplicate() as VocationDef
	vocation.nodes = vocation.nodes.duplicate()
	var node_index := vocation.nodes.find(vocation.find_node_def(node_id))
	var node_def := vocation.nodes[node_index].duplicate() as VocationNodeDef
	node_def.bonus = PassiveNodeBonus.new()
	node_def.bonus.description = "Testregel."
	node_def.bonus.rules = [rule] as Array[PassiveRuleDef]
	vocation.nodes[node_index] = node_def
	catalog.vocations[index] = vocation
	meta.vocations = catalog
	copy.meta_progression = meta
	return copy
