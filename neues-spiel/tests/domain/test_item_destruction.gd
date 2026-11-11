extends GutTest

# Neu, ohne TS-Vorlage: `ItemDestruction` (Aufräumen im Inventar). Fixture wie beim Verbessern:
# hat-1 im aktiven Raster, ring-1 und locked-1 im Lager.


func test_an_item_in_the_active_grid_may_be_destroyed() -> void:
	var state := ItemUpgradeFixture.base_state()

	assert_true(
		(
			ItemDestruction
			. plan_item_destruction(state, "hat-1", ItemUpgradeFixture.build_content())
			. is_ok
		)
	)


func test_an_item_in_the_storage_may_be_destroyed() -> void:
	var state := ItemUpgradeFixture.base_state()

	assert_true(
		(
			ItemDestruction
			. plan_item_destruction(state, "ring-1", ItemUpgradeFixture.build_content())
			. is_ok
		)
	)


func test_an_unknown_instance_is_refused_with_its_code() -> void:
	var state := ItemUpgradeFixture.base_state()

	var outcome := ItemDestruction.plan_item_destruction(
		state, "no-such-instance", ItemUpgradeFixture.build_content()
	)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.ITEM_DESTROY_UNKNOWN_INSTANCE)


func test_destroying_removes_only_that_item_and_its_level() -> void:
	var state := ItemUpgradeFixture.state({"ingot_copper": 5}, {"hat-1": 2, "ring-1": 1})

	var after := ItemDestruction.apply_item_destruction(state, "ring-1")

	assert_eq(after.holdings.active_grid.size(), 1)
	assert_eq(after.holdings.storage_grid.size(), 2, "locked-1 und der Stapel Kupferbarren")
	assert_eq(after.holdings.storage_grid[1].instance_id, "locked-1")
	assert_eq(after.item_upgrades, {"hat-1": 2})
	assert_eq(ItemUpgradeFixture.materials(after), {"ingot_copper": 5}, "es gibt nichts zurück")


func test_destroying_an_item_of_the_active_grid_empties_it() -> void:
	var state := ItemUpgradeFixture.base_state()

	var after := ItemDestruction.apply_item_destruction(state, "hat-1")

	assert_eq(after.holdings.active_grid.size(), 0)
	assert_eq(after.holdings.storage_grid.size(), 4, "zwei Stapel Barren, ring-1, locked-1")


func test_it_does_not_mutate_the_state_it_was_given() -> void:
	var state := ItemUpgradeFixture.state({}, {"hat-1": 2})

	ItemDestruction.apply_item_destruction(state, "hat-1")

	assert_eq(state.holdings.active_grid.size(), 1)
	assert_eq(state.item_upgrades, {"hat-1": 2})
