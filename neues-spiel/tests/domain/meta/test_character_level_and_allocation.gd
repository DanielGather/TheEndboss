extends GutTest

# Neu (Wunsch von Daniel vom 15.11.2026): Charakter-Level aus EP (Kills mal EP je Kill), ein Punkt
# je Level-up, und die Regeln zum Vergeben und Zurücknehmen von Knoten im Passivbaum.

var _config: PassiveTreeConfig
var _tree: PassiveTree


func before_each() -> void:
	_config = PassiveTreeFixture.build_config()
	_tree = PassiveTree.build(_config)


# Charakter-Level


func test_the_level_rises_with_the_table_and_then_keeps_the_last_entry() -> void:
	assert_eq(CharacterLevel.from_xp(0, _config).level, 1)
	assert_eq(CharacterLevel.from_xp(9, _config).level, 1)
	assert_eq(CharacterLevel.from_xp(10, _config).level, 2)
	assert_eq(CharacterLevel.from_xp(29, _config).level, 2)
	assert_eq(CharacterLevel.from_xp(30, _config).level, 3)
	assert_eq(CharacterLevel.from_xp(50, _config).level, 4, "danach je 20")


func test_the_progress_shows_the_xp_into_the_level_and_to_the_next() -> void:
	var info := CharacterLevel.from_xp(25, _config)

	assert_eq(info.xp_into_level, 15)
	assert_eq(info.xp_for_next, 20)
	assert_eq(info.total_points, 1)


func test_the_highest_level_stops_the_rise() -> void:
	var info := CharacterLevel.from_xp(100000, _config)

	assert_eq(info.level, 5)
	assert_true(info.is_max_level())
	assert_eq(info.total_points, 4)


func test_the_xp_come_from_the_kills() -> void:
	_config.xp_per_kill = 2.5

	assert_eq(CharacterLevel.xp_from_kills(4, _config), 10)
	assert_eq(CharacterLevel.from_kills(4, _config).level, 2)


# Vergeben und Zurücknehmen


func _allocate(allocated: PackedStringArray, node_id: String, points: int = 10) -> Outcome:
	return PassiveAllocation.plan_allocate(_tree, allocated, node_id, points)


func test_a_node_next_to_the_start_can_be_allocated() -> void:
	var plan := _allocate(PackedStringArray(), "way:start:fire:0")

	assert_true(plan.is_ok)
	assert_eq(
		(plan as PassiveAllocationPlan).allocated_ids, PackedStringArray(["way:start:fire:0"])
	)


func test_a_node_far_from_the_tree_is_not_reachable() -> void:
	var plan := _allocate(PackedStringArray(), "fire:notable")

	assert_eq(plan.code, ErrorCodes.PASSIVE_NODE_NOT_REACHABLE)


func test_without_points_nothing_is_allocated() -> void:
	assert_eq(
		_allocate(PackedStringArray(), "way:start:fire:0", 0).code, ErrorCodes.PASSIVE_NO_POINTS
	)


func test_unknown_and_already_allocated_nodes_are_refused() -> void:
	var allocated := PackedStringArray(["way:start:fire:0"])

	assert_eq(_allocate(allocated, "nope").code, ErrorCodes.PASSIVE_UNKNOWN_NODE)
	assert_eq(
		_allocate(allocated, "way:start:fire:0").code, ErrorCodes.PASSIVE_NODE_ALREADY_ALLOCATED
	)
	assert_eq(_allocate(allocated, "start").code, ErrorCodes.PASSIVE_NODE_ALREADY_ALLOCATED)


func test_the_outer_node_can_be_refunded_but_not_one_others_hang_on() -> void:
	var allocated := PackedStringArray(["way:start:fire:0", "way:start:fire:1"])

	assert_eq(
		PassiveAllocation.plan_refund(_tree, allocated, "way:start:fire:0").code,
		ErrorCodes.PASSIVE_REFUND_DISCONNECTS
	)
	var plan := PassiveAllocation.plan_refund(_tree, allocated, "way:start:fire:1")
	assert_true(plan.is_ok)
	assert_eq(
		(plan as PassiveAllocationPlan).allocated_ids, PackedStringArray(["way:start:fire:0"])
	)


func test_the_start_and_unallocated_nodes_are_not_refunded() -> void:
	var none := PackedStringArray()

	assert_eq(
		PassiveAllocation.plan_refund(_tree, none, "start").code, ErrorCodes.PASSIVE_NODE_IS_START
	)
	assert_eq(
		PassiveAllocation.plan_refund(_tree, none, "way:start:fire:0").code,
		ErrorCodes.PASSIVE_NODE_NOT_ALLOCATED
	)


func test_the_free_points_are_the_level_points_minus_the_allocated_nodes() -> void:
	var level := CharacterLevel.from_xp(50, _config)

	assert_eq(PassiveAllocation.get_available_points(level, PackedStringArray()), 3)
	assert_eq(PassiveAllocation.get_available_points(level, PackedStringArray(["a", "b"])), 1)
	assert_eq(
		PassiveAllocation.get_available_points(level, PackedStringArray(["a", "b", "c", "d"])), 0
	)


func test_keep_connected_drops_unknown_and_cut_off_nodes() -> void:
	var allocated := PackedStringArray(
		["way:start:fire:0", "gone", "fire:small:0", "way:start:life:0"]
	)

	assert_eq(
		PassiveAllocation.keep_connected(_tree, allocated),
		PackedStringArray(["way:start:fire:0", "way:start:life:0"]),
		"fire:small:0 hängt ohne way:start:fire:1 in der Luft"
	)


func test_the_bonus_adds_up_the_allocated_nodes() -> void:
	var allocated := PackedStringArray(
		["way:start:fire:0", "way:start:fire:1", "fire:small:0", "fire:notable", "way:start:life:0"]
	)

	var bonus := PassiveAllocation.compute_bonus(_tree, allocated)

	# Zwei Wegknoten (+0,05) und ein kleiner Knoten (+0,1); der Wegknoten zum Leben gibt +1.
	assert_almost_eq(bonus.attack_damage, 0.2, 0.0001)
	assert_almost_eq(bonus.crit_chance, 0.02, 0.0001)
	assert_eq(bonus.max_hp, 1.0)


func test_a_keystone_brings_its_feature_for_the_fireball() -> void:
	var allocated := PackedStringArray(["keystone:doppelfeuer", "way:start:fire:0"])

	var effects := PassiveAllocation.active_effects(_tree, allocated)

	assert_eq(effects.size(), 1)
	assert_true(effects[0] is AdditionalProjectilesEffect)
