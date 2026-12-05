extends GutTest

# Neu (PRD Berufungen und Passivbaum 4.1, Etappe 2): Zurücknehmen, Wechseln (kostet Schwarzglut,
# lässt die Punkte), Kürzen der Vergabe beim Lesen und die Regeln vergebener Knoten
# (`VocationAllocation`). Test-Katalog: `VocationFixture`.

const UNLOCKED: Dictionary[String, int] = {"deathknight": 1, "warlock": 4, "soul_shepherd": 2}

var _catalog: VocationCatalog


func before_each() -> void:
	_catalog = VocationFixture.catalog()


func _records(tiers: Dictionary[String, int] = UNLOCKED) -> Dictionary[String, BossRecord]:
	return VocationFixture.records(tiers)


func _state(vocation_id: StringName, node_ids: Array[String] = []) -> VocationState:
	return VocationState.create(vocation_id, PackedStringArray(node_ids))


func _assert_failure(outcome: Outcome, expected_code: String) -> void:
	assert_false(outcome.is_ok, "erwartet %s" % expected_code)
	assert_eq(outcome.code, expected_code, outcome.message)
	assert_false(outcome is VocationPlan, "ein Fehlschlag trägt keinen Plan")


# Zurücknehmen


func test_refunding_a_leaf_frees_its_point() -> void:
	var state := _state(&"erste", ["stamm_1", "stamm_2", "b_1"])

	var plan := VocationAllocation.plan_refund(state, _catalog, _records(), &"b_1")

	assert_true(plan.is_ok, plan.message)
	var after := (plan as VocationPlan).vocation_after
	assert_eq(after.node_ids, PackedStringArray(["stamm_1", "stamm_2"]))
	assert_eq(after.vocation_id, &"erste")
	assert_eq((plan as VocationPlan).black_ember_cost, 0)


func test_a_node_with_an_allocated_child_cannot_be_refunded() -> void:
	_assert_failure(
		VocationAllocation.plan_refund(
			_state(&"erste", ["stamm_1", "stamm_2", "b_1"]), _catalog, _records(), &"stamm_2"
		),
		ErrorCodes.VOCATION_REFUND_DISCONNECTS
	)


func test_a_node_that_is_not_allocated_cannot_be_refunded() -> void:
	_assert_failure(
		VocationAllocation.plan_refund(_state(&"erste", ["stamm_1"]), _catalog, _records(), &"a_1"),
		ErrorCodes.VOCATION_NODE_NOT_ALLOCATED
	)
	_assert_failure(
		VocationAllocation.plan_refund(VocationState.create_empty(), _catalog, _records(), &"a_1"),
		ErrorCodes.VOCATION_NOT_CHOSEN
	)


# Wechseln


func test_a_change_costs_black_ember_empties_the_allocation_and_keeps_the_points() -> void:
	var state := _state(&"erste", ["stamm_1", "stamm_2", "a_1"])

	var plan := VocationAllocation.plan_change(state, _catalog, _records(), &"zweite", 3)

	assert_true(plan.is_ok, plan.message)
	var vocation_plan := plan as VocationPlan
	assert_eq(vocation_plan.vocation_after.vocation_id, &"zweite")
	assert_eq(vocation_plan.vocation_after.node_ids, PackedStringArray())
	assert_eq(vocation_plan.black_ember_cost, 3)
	assert_eq(
		VocationAllocation.get_available_points(vocation_plan.vocation_after, _catalog, _records()),
		6
	)


func test_a_change_without_enough_black_ember_is_rejected() -> void:
	var outcome := VocationAllocation.plan_change(
		_state(&"erste"), _catalog, _records(), &"zweite", 2
	)

	_assert_failure(outcome, ErrorCodes.VOCATION_CHANGE_NO_CURRENCY)
	assert_string_contains(outcome.message, "3")


func test_a_change_to_the_same_vocation_is_rejected() -> void:
	_assert_failure(
		VocationAllocation.plan_change(_state(&"erste"), _catalog, _records(), &"erste", 9),
		ErrorCodes.VOCATION_ALREADY_CHOSEN
	)


func test_a_change_needs_a_chosen_known_vocation_and_the_unlock() -> void:
	_assert_failure(
		VocationAllocation.plan_change(
			VocationState.create_empty(), _catalog, _records(), &"zweite", 9
		),
		ErrorCodes.VOCATION_NOT_CHOSEN
	)
	_assert_failure(
		VocationAllocation.plan_change(_state(&"erste"), _catalog, _records(), &"dritte", 9),
		ErrorCodes.VOCATION_UNKNOWN
	)
	_assert_failure(
		VocationAllocation.plan_change(
			_state(&"erste"), _catalog, _records({"warlock": 4}), &"zweite", 9
		),
		ErrorCodes.VOCATION_LOCKED
	)


# Kürzen beim Lesen


func test_lost_points_take_back_the_last_allocated_nodes_first() -> void:
	var state := _state(&"erste", ["stamm_1", "stamm_2", "b_1", "a_1", "a_2", "kern_a"])
	var four := _records({"deathknight": 2, "warlock": 2})

	assert_eq(
		VocationAllocation.get_allocated(state, _catalog, four),
		PackedStringArray(["stamm_1", "stamm_2", "b_1", "a_1"])
	)
	assert_eq(VocationAllocation.get_available_points(state, _catalog, four), 0)


func test_unknown_duplicate_unconnected_nodes_and_a_second_core_do_not_count() -> void:
	_catalog = VocationFixture.catalog(8)
	var state := _state(
		&"erste",
		[
			"stamm_1",
			"weg",
			"stamm_1",
			"a_2",
			"stamm_2",
			"a_1",
			"a_2",
			"kern_a",
			"b_1",
			"b_2",
			"kern_b"
		]
	)

	assert_eq(
		VocationAllocation.get_allocated(
			state, _catalog, _records({"deathknight": 4, "warlock": 4})
		),
		PackedStringArray(["stamm_1", "stamm_2", "a_1", "a_2", "kern_a", "b_1", "b_2"])
	)


# Regeln


func test_the_rules_of_the_allocated_nodes_are_collected() -> void:
	var rule := CharacterRulesFixture.MarkerRule.new()
	var other_rule := CharacterRulesFixture.MarkerRule.new()
	_give_rule(&"stamm_1", rule)
	_give_rule(&"a_1", other_rule)

	var rules := VocationAllocation.collect_rules(
		_state(&"erste", ["stamm_1"]), _catalog, _records()
	)

	assert_eq(rules, [rule] as Array[PassiveRuleDef])
	assert_eq(
		VocationAllocation.collect_rules(VocationState.create_empty(), _catalog, _records()),
		[] as Array[PassiveRuleDef]
	)


## Der Knoten der Berufung „erste“ trägt diese Regel.
func _give_rule(node_id: StringName, rule: PassiveRuleDef) -> void:
	var bonus := PassiveNodeBonus.new()
	bonus.description = "Testregel."
	bonus.rules = [rule] as Array[PassiveRuleDef]
	_catalog.find_vocation(&"erste").find_node_def(node_id).bonus = bonus
