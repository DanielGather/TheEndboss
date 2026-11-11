extends GutTest

# Portiert aus itemUpgrade.test.ts (TheIdle), 14 Tests: "getUpgradeBonusPercent" (5),
# "planItemUpgrade" (8) und "getItemUpgradeLevel" (1). "applyItemUpgrade" (3) steht in
# test_item_upgrade_apply.gd. Die 7 Tests zu `findItemUpgradesPatchViolation` entfallen
# (Beschluss 7: kein Client, dem ein Server misstrauen müsste; die Struktur prüft
# `SaveData.from_dict` beim Laden, siehe NOTES.md).
#
# Wie in der Referenz laufen sie mit einer Fixture statt der echten Config (ItemUpgradeFixture:
# test_hat, test_ring, test_locked), damit Balancing-Änderungen die Tests nicht brechen.
#
# Unterschiede zur Referenz: Die Upgrade-Config ist eine `ItemUpgradeConfig` (Parameter statt Map
# mit Default), der Zustand ein `ItemUpgradeState`, und `plan_item_upgrade` gibt ein `Outcome`
# zurück (Erfolg: `ItemUpgradePlan`). Zusätze am Ende: Fälle ohne TS-Vorlage.

var _upgrade_config: ItemUpgradeConfig


func before_each() -> void:
	_upgrade_config = ItemUpgradeFixture.build_upgrade_config()


func _approved_plan(state: ItemUpgradeState, instance_id: String) -> ItemUpgradePlan:
	var outcome := ItemUpgrade.plan_item_upgrade(state, instance_id, _upgrade_config)
	assert_true(outcome.is_ok, "erwartet einen gültigen Plan, bekam %s" % outcome.code)
	return outcome as ItemUpgradePlan


func _assert_rejected(outcome: Outcome, expected_code: String) -> void:
	assert_false(outcome.is_ok)
	assert_eq(outcome.code, expected_code)


# get_upgrade_bonus_percent


func test_the_bonus_is_0_for_an_unupgraded_item() -> void:
	assert_eq(ItemUpgrade.get_upgrade_bonus_percent("test_hat", 0, _upgrade_config), 0.0)


func test_the_steps_add_up_5_10_15_gives_5_15_and_30_percent_in_total() -> void:
	assert_eq(ItemUpgrade.get_upgrade_bonus_percent("test_hat", 1, _upgrade_config), 5.0)
	assert_eq(ItemUpgrade.get_upgrade_bonus_percent("test_hat", 2, _upgrade_config), 15.0)
	assert_eq(ItemUpgrade.get_upgrade_bonus_percent("test_hat", 3, _upgrade_config), 30.0)


func test_an_item_with_5_percent_per_step_gives_5_10_and_15_percent_in_total() -> void:
	assert_eq(ItemUpgrade.get_upgrade_bonus_percent("test_ring", 1, _upgrade_config), 5.0)
	assert_eq(ItemUpgrade.get_upgrade_bonus_percent("test_ring", 2, _upgrade_config), 10.0)
	assert_eq(ItemUpgrade.get_upgrade_bonus_percent("test_ring", 3, _upgrade_config), 15.0)


func test_the_bonus_stops_at_the_last_step_when_a_saved_level_is_above_the_config() -> void:
	assert_eq(ItemUpgrade.get_upgrade_bonus_percent("test_hat", 99, _upgrade_config), 30.0)


func test_the_bonus_is_0_for_a_non_upgradable_or_unknown_item() -> void:
	assert_eq(ItemUpgrade.get_upgrade_bonus_percent("test_locked", 2, _upgrade_config), 0.0)
	assert_eq(ItemUpgrade.get_upgrade_bonus_percent("ghost_item", 2, _upgrade_config), 0.0)


# plan_item_upgrade


func test_the_first_step_is_approved_for_an_unupgraded_item_and_names_the_step() -> void:
	var outcome := ItemUpgrade.plan_item_upgrade(
		ItemUpgradeFixture.base_state(), "hat-1", _upgrade_config
	)

	assert_true(outcome.is_ok)
	var plan := outcome as ItemUpgradePlan
	assert_not_null(plan)
	if plan == null:
		return
	assert_eq(plan.instance_id, "hat-1")
	assert_eq(plan.item_id, "test_hat")
	assert_eq(plan.new_level, 1)
	assert_eq(plan.step.bonus_percent, 5.0)


func test_an_item_in_the_storage_grid_is_approved_as_well() -> void:
	var plan := _approved_plan(ItemUpgradeFixture.base_state(), "ring-1")

	assert_eq(plan.new_level, 1)


func test_the_next_steps_cost_is_used_once_the_item_has_been_upgraded() -> void:
	var state := ItemUpgradeFixture.state({"ingot_copper": 20, "ingot_iron": 5}, {"hat-1": 1})

	var plan := _approved_plan(state, "hat-1")

	assert_eq(plan.new_level, 2)
	assert_eq(plan.step.cost.size(), 1)
	assert_eq(plan.step.cost[0].item_id, "ingot_copper")
	assert_eq(plan.step.cost[0].quantity, 4)


func test_an_instance_that_lies_in_neither_grid_is_rejected() -> void:
	var outcome := ItemUpgrade.plan_item_upgrade(
		ItemUpgradeFixture.base_state(), "ghost", _upgrade_config
	)

	_assert_rejected(outcome, ErrorCodes.ITEM_UPGRADE_UNKNOWN_INSTANCE)


func test_an_item_without_upgrade_steps_is_rejected() -> void:
	var outcome := ItemUpgrade.plan_item_upgrade(
		ItemUpgradeFixture.base_state(), "locked-1", _upgrade_config
	)

	_assert_rejected(outcome, ErrorCodes.ITEM_UPGRADE_NOT_UPGRADABLE)


func test_an_item_that_already_reached_its_highest_level_is_rejected() -> void:
	var state := ItemUpgradeFixture.state({"ingot_copper": 20, "ingot_iron": 5}, {"hat-1": 3})

	var outcome := ItemUpgrade.plan_item_upgrade(state, "hat-1", _upgrade_config)

	_assert_rejected(outcome, ErrorCodes.ITEM_UPGRADE_MAX_LEVEL)


func test_not_enough_material_is_rejected() -> void:
	var state := ItemUpgradeFixture.state({"ingot_copper": 1}, {})

	var outcome := ItemUpgrade.plan_item_upgrade(state, "hat-1", _upgrade_config)

	_assert_rejected(outcome, ErrorCodes.ITEM_UPGRADE_MISSING_MATERIALS)


func test_every_cost_entry_of_the_step_is_needed_not_just_the_first() -> void:
	var state := ItemUpgradeFixture.state({"ingot_copper": 20}, {"hat-1": 2})

	var outcome := ItemUpgrade.plan_item_upgrade(state, "hat-1", _upgrade_config)

	_assert_rejected(outcome, ErrorCodes.ITEM_UPGRADE_MISSING_MATERIALS)


# get_item_upgrade_level


func test_a_missing_entry_counts_as_level_0() -> void:
	assert_eq(ItemUpgrade.get_item_upgrade_level({}, "hat-1"), 0)
	assert_eq(ItemUpgrade.get_item_upgrade_level({"hat-1": 2}, "hat-1"), 2)


# Zusätze: Fälle ohne TS-Vorlage


func test_planning_does_not_change_the_state() -> void:
	var state := ItemUpgradeFixture.base_state()

	ItemUpgrade.plan_item_upgrade(state, "hat-1", _upgrade_config)

	assert_eq(ItemUpgradeFixture.materials(state), {"ingot_copper": 20, "ingot_iron": 5})
	assert_eq(state.item_upgrades, {})


func test_the_failure_codes_carry_a_readable_message() -> void:
	var base_state := ItemUpgradeFixture.base_state()
	var unknown := ItemUpgrade.plan_item_upgrade(base_state, "ghost", _upgrade_config)
	var locked := ItemUpgrade.plan_item_upgrade(base_state, "locked-1", _upgrade_config)
	var maxed := ItemUpgrade.plan_item_upgrade(
		ItemUpgradeFixture.state({"ingot_copper": 20, "ingot_iron": 5}, {"hat-1": 3}),
		"hat-1",
		_upgrade_config
	)
	var poor := ItemUpgrade.plan_item_upgrade(
		ItemUpgradeFixture.state({}, {}), "hat-1", _upgrade_config
	)

	for failure: Outcome in [unknown, locked, maxed, poor]:
		assert_false(failure.message.is_empty(), failure.code)


func test_the_instance_is_looked_up_in_the_active_grid_before_the_storage() -> void:
	# Dieselbe Instanz-ID darf es nie zweimal geben; kommt sie doch vor, gewinnt das aktive Raster.
	var active_entries: Array[GridItemEntry] = [GridItemEntry.create("dup", "test_hat", 0, 0, 0)]
	var storage_entries: Array[GridItemEntry] = [GridItemEntry.create("dup", "test_ring", 0, 0, 0)]
	var state := ItemUpgradeState.create(
		SaveFixture.holdings_with(
			{"ingot_copper": 20},
			ItemUpgradeFixture.build_content(),
			ItemHoldings.create(active_entries, storage_entries)
		),
		{}
	)

	var plan := _approved_plan(state, "dup")

	assert_eq(plan.item_id, "test_hat")
