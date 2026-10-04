extends GutTest

# Portiert aus itemUpgrade.test.ts (TheIdle), 3 Tests: "applyItemUpgrade". Die übrigen Tests der
# Datei stehen in test_item_upgrade.gd. Die Fixture ist dieselbe (ItemUpgradeFixture).
#
# Unterschied zur Referenz: `apply_item_upgrade` gibt den ganzen neuen `ItemUpgradeState` zurück
# statt nur `inventory` und `itemUpgrades`; die beiden Raster sind dieselben Listen wie im Eingang.

var _upgrade_config: ItemUpgradeConfig


func before_each() -> void:
	_upgrade_config = ItemUpgradeFixture.build_upgrade_config()


func _approved_plan(state: ItemUpgradeState, instance_id: String) -> ItemUpgradePlan:
	var outcome := ItemUpgrade.plan_item_upgrade(state, instance_id, _upgrade_config)
	assert_true(outcome.is_ok, "erwartet einen gültigen Plan, bekam %s" % outcome.code)
	return outcome as ItemUpgradePlan


func test_it_consumes_the_steps_cost_and_raises_the_level_of_that_instance_only() -> void:
	var state := ItemUpgradeFixture.state({"ingot_copper": 20, "ingot_iron": 5}, {"ring-1": 2})

	var upgraded := ItemUpgrade.apply_item_upgrade(state, _approved_plan(state, "hat-1"))

	assert_eq(upgraded.inventory, {"ingot_copper": 18, "ingot_iron": 5})
	assert_eq(upgraded.item_upgrades, {"ring-1": 2, "hat-1": 1})


func test_it_consumes_every_cost_entry_of_a_multi_material_step() -> void:
	var state := ItemUpgradeFixture.state({"ingot_copper": 20, "ingot_iron": 5}, {"hat-1": 2})

	var upgraded := ItemUpgrade.apply_item_upgrade(state, _approved_plan(state, "hat-1"))

	assert_eq(upgraded.inventory, {"ingot_copper": 14, "ingot_iron": 4})
	assert_eq(upgraded.item_upgrades["hat-1"], 3)


func test_it_does_not_mutate_the_state_it_was_given() -> void:
	var state := ItemUpgradeFixture.base_state()

	ItemUpgrade.apply_item_upgrade(state, _approved_plan(state, "hat-1"))

	assert_eq(state.inventory, {"ingot_copper": 20, "ingot_iron": 5})
	assert_eq(state.item_upgrades, {})


# Zusätze: Fälle ohne TS-Vorlage


func test_it_leaves_the_grids_of_the_state_alone() -> void:
	var state := ItemUpgradeFixture.base_state()

	var upgraded := ItemUpgrade.apply_item_upgrade(state, _approved_plan(state, "hat-1"))

	assert_same(upgraded.active_grid, state.active_grid)
	assert_same(upgraded.storage_grid, state.storage_grid)


func test_a_step_that_costs_exactly_what_is_there_leaves_the_slot_at_0() -> void:
	# Wie beim Mengen-Inventar bleibt der Slot mit Menge 0 stehen (adjustInventoryQuantity).
	var state := ItemUpgradeFixture.state({"ingot_copper": 2}, {})

	var upgraded := ItemUpgrade.apply_item_upgrade(state, _approved_plan(state, "hat-1"))

	assert_eq(upgraded.inventory, {"ingot_copper": 0})


func test_upgrading_step_by_step_reaches_the_highest_level_and_then_stops() -> void:
	var state := ItemUpgradeFixture.state({"ingot_copper": 50, "ingot_iron": 5}, {})

	for expected_level: int in [1, 2, 3]:
		var plan := _approved_plan(state, "hat-1")
		assert_eq(plan.new_level, expected_level)
		state = ItemUpgrade.apply_item_upgrade(state, plan)

	assert_eq(state.item_upgrades["hat-1"], 3)
	assert_eq(state.inventory, {"ingot_copper": 38, "ingot_iron": 4})
	var after_last := ItemUpgrade.plan_item_upgrade(state, "hat-1", _upgrade_config)
	assert_eq(after_last.code, ErrorCodes.ITEM_UPGRADE_MAX_LEVEL)
