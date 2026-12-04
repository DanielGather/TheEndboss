extends GutTest

# Neu (PRD Berufungen und Passivbaum 4.1, Etappe 2): Punkte, Freischaltung, Wählen und Vergeben
# einer Berufung als reine Entscheidung (`VocationAllocation`). Punkte = Summe der geschafften
# Stufen aller Bosse, höchstens 6 vergebbar; frei erst nach dem ersten Sieg über den Deathknight;
# nur eine Kernregel. Test-Katalog: `VocationFixture`.

const UNLOCKED: Dictionary[String, int] = {"deathknight": 1, "warlock": 4, "soul_shepherd": 2}

var _catalog: VocationCatalog


func before_each() -> void:
	_catalog = VocationFixture.catalog()


func _records(tiers: Dictionary[String, int] = UNLOCKED) -> Dictionary[String, BossRecord]:
	return VocationFixture.records(tiers)


func _state(vocation_id: StringName, node_ids: Array[String] = []) -> VocationState:
	return VocationState.create(vocation_id, PackedStringArray(node_ids))


## Vergibt diese Knoten nacheinander über `plan_allocate` und gibt den Stand danach zurück.
func _allocate_all(
	state: VocationState, node_ids: Array[StringName], records: Dictionary[String, BossRecord]
) -> VocationState:
	var current := state
	for node_id in node_ids:
		var plan := VocationAllocation.plan_allocate(current, _catalog, records, node_id)
		assert_true(plan.is_ok, "%s: %s" % [node_id, plan.message])
		if plan.is_ok:
			current = (plan as VocationPlan).vocation_after
	return current


func _assert_failure(outcome: Outcome, expected_code: String) -> void:
	assert_false(outcome.is_ok, "erwartet %s" % expected_code)
	assert_eq(outcome.code, expected_code, outcome.message)
	assert_false(outcome is VocationPlan, "ein Fehlschlag trägt keinen Plan")


# Punkte und Freischaltung


func test_the_points_are_the_sum_of_the_cleared_tiers() -> void:
	var records := _records({"warlock": 3, "deathknight": 2, "archivist": 1, "soul_shepherd": 0})

	assert_eq(VocationAllocation.count_earned_points(records), 6)
	assert_eq(VocationAllocation.count_earned_points(_records({})), 0)


func test_only_a_victory_over_the_deathknight_unlocks_the_vocations() -> void:
	assert_false(VocationAllocation.is_unlocked(_records({"warlock": 4}), _catalog))
	assert_false(VocationAllocation.is_unlocked(_records({"deathknight": 0}), _catalog))
	assert_true(VocationAllocation.is_unlocked(_records({"deathknight": 1}), _catalog))


func test_at_most_six_points_can_be_allocated() -> void:
	var records := _records({"deathknight": 4, "warlock": 4, "soul_shepherd": 4, "archivist": 1})

	assert_eq(VocationAllocation.count_earned_points(records), 13)
	assert_eq(VocationAllocation.get_available_points(_state(&"erste"), _catalog, records), 6)


func test_without_the_unlock_there_are_no_points_and_nothing_is_allocated() -> void:
	var state := _state(&"erste", ["stamm_1", "stamm_2"])
	var locked := _records({"deathknight": 0, "warlock": 4})

	assert_eq(VocationAllocation.get_available_points(state, _catalog, locked), 0)
	assert_eq(VocationAllocation.get_allocated(state, _catalog, locked), PackedStringArray())


# Wählen


func test_the_first_choice_is_free_and_starts_empty() -> void:
	var plan := VocationAllocation.plan_choose(
		VocationState.create_empty(), _catalog, _records(), &"zweite"
	)

	assert_true(plan.is_ok, plan.message)
	var vocation_plan := plan as VocationPlan
	assert_eq(vocation_plan.vocation_after.vocation_id, &"zweite")
	assert_eq(vocation_plan.vocation_after.node_ids, PackedStringArray())
	assert_eq(vocation_plan.black_ember_cost, 0)


func test_choosing_is_locked_before_the_deathknight() -> void:
	_assert_failure(
		VocationAllocation.plan_choose(
			VocationState.create_empty(), _catalog, _records({"warlock": 2}), &"erste"
		),
		ErrorCodes.VOCATION_LOCKED
	)


func test_an_unknown_vocation_cannot_be_chosen() -> void:
	_assert_failure(
		VocationAllocation.plan_choose(
			VocationState.create_empty(), _catalog, _records(), &"dritte"
		),
		ErrorCodes.VOCATION_UNKNOWN
	)


func test_a_second_choice_goes_through_the_change() -> void:
	_assert_failure(
		VocationAllocation.plan_choose(_state(&"erste"), _catalog, _records(), &"zweite"),
		ErrorCodes.VOCATION_ALREADY_CHOSEN
	)


func test_a_vocation_that_no_longer_exists_counts_as_none() -> void:
	var gone := _state(&"verschwunden", ["stamm_1"])

	assert_null(VocationAllocation.find_vocation(gone, _catalog))
	assert_true(VocationAllocation.plan_choose(gone, _catalog, _records(), &"erste").is_ok)


# Vergeben


func test_allocating_appends_the_node_and_uses_a_point() -> void:
	var plan := VocationAllocation.plan_allocate(_state(&"erste"), _catalog, _records(), &"stamm_1")

	assert_true(plan.is_ok, plan.message)
	var after := (plan as VocationPlan).vocation_after
	assert_eq(after.node_ids, PackedStringArray(["stamm_1"]))
	assert_eq(VocationAllocation.get_available_points(after, _catalog, _records()), 5)


func test_allocating_needs_a_chosen_vocation() -> void:
	_assert_failure(
		VocationAllocation.plan_allocate(
			VocationState.create_empty(), _catalog, _records(), &"stamm_1"
		),
		ErrorCodes.VOCATION_NOT_CHOSEN
	)


func test_allocating_is_locked_before_the_deathknight() -> void:
	_assert_failure(
		VocationAllocation.plan_allocate(
			_state(&"erste"), _catalog, _records({"warlock": 4}), &"stamm_1"
		),
		ErrorCodes.VOCATION_LOCKED
	)


func test_an_unknown_node_cannot_be_allocated() -> void:
	_assert_failure(
		VocationAllocation.plan_allocate(_state(&"erste"), _catalog, _records(), &"c_1"),
		ErrorCodes.VOCATION_UNKNOWN
	)


func test_a_node_is_only_reachable_after_its_parent() -> void:
	_assert_failure(
		VocationAllocation.plan_allocate(_state(&"erste"), _catalog, _records(), &"a_1"),
		ErrorCodes.VOCATION_NODE_NOT_REACHABLE
	)
	_assert_failure(
		VocationAllocation.plan_allocate(_state(&"erste"), _catalog, _records(), &"stamm_2"),
		ErrorCodes.VOCATION_NODE_NOT_REACHABLE
	)


func test_a_node_cannot_be_allocated_twice() -> void:
	_assert_failure(
		VocationAllocation.plan_allocate(
			_state(&"erste", ["stamm_1"]), _catalog, _records(), &"stamm_1"
		),
		ErrorCodes.VOCATION_NODE_ALREADY_ALLOCATED
	)


func test_without_a_free_point_nothing_is_allocated() -> void:
	var two_points := _records({"deathknight": 1, "warlock": 1})
	var state := _allocate_all(_state(&"erste"), [&"stamm_1", &"stamm_2"], two_points)

	_assert_failure(
		VocationAllocation.plan_allocate(state, _catalog, two_points, &"a_1"),
		ErrorCodes.VOCATION_NO_POINTS
	)


func test_six_points_reach_one_whole_branch_and_one_node_of_the_other() -> void:
	var state := _allocate_all(
		_state(&"erste"), [&"stamm_1", &"stamm_2", &"a_1", &"a_2", &"kern_a", &"b_1"], _records()
	)

	assert_eq(VocationAllocation.get_available_points(state, _catalog, _records()), 0)
	_assert_failure(
		VocationAllocation.plan_allocate(state, _catalog, _records(), &"b_2"),
		ErrorCodes.VOCATION_NO_POINTS
	)


func test_only_one_core_rule_can_be_allocated() -> void:
	_catalog = VocationFixture.catalog(8)
	var eight := _records({"deathknight": 4, "warlock": 4})
	var state := _allocate_all(
		_state(&"erste"), [&"stamm_1", &"stamm_2", &"a_1", &"a_2", &"kern_a", &"b_1", &"b_2"], eight
	)

	assert_eq(VocationAllocation.get_available_points(state, _catalog, eight), 1)
	_assert_failure(
		VocationAllocation.plan_allocate(state, _catalog, eight, &"kern_b"),
		ErrorCodes.VOCATION_CORE_EXCLUSIVE
	)
