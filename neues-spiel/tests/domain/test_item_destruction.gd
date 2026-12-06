extends GutTest

# Neu, ohne TS-Vorlage: `ItemDestruction` (Aufräumen im Inventar). Der kleine Inhalt der
# Config-Tests mit drei Test-Stücken: hat-1 im aktiven Raster, ring-1 und locked-1 im Lager (hinten
# rechts; die Materialien liegen als Stapel davor).


func _content() -> GameContent:
	var content := ContentFixture.build_content()
	for item_id: String in ["test_hat", "test_ring", "test_locked"]:
		content.items.append(ContentFixture.build_equipment(item_id))
	content.items.append(ContentFixture.build_stackable("ingot_iron"))
	return content


func _holdings(materials: Dictionary[String, int]) -> ItemHoldings:
	var holdings := SaveFixture.holdings_with(materials, _content())
	var active_entries: Array[GridItemEntry] = [GridItemEntry.create("hat-1", "test_hat", 0, 0, 0)]
	var storage_entries: Array[GridItemEntry] = []
	storage_entries.append_array(holdings.storage_grid)
	storage_entries.append(GridItemEntry.create("ring-1", "test_ring", 10, 10, 0))
	storage_entries.append(GridItemEntry.create("locked-1", "test_locked", 11, 11, 0))
	return holdings.with_active_grid(active_entries).with_storage_grid(storage_entries)


## 20 Kupferbarren, 5 Eisenbarren.
func _base_holdings() -> ItemHoldings:
	return _holdings({"ingot_copper": 20, "ingot_iron": 5})


func test_an_item_in_the_active_grid_may_be_destroyed() -> void:
	var plan := ItemDestruction.plan_item_destruction(_base_holdings(), "hat-1", _content())

	assert_true(plan.is_ok)


func test_an_item_in_the_storage_may_be_destroyed() -> void:
	var plan := ItemDestruction.plan_item_destruction(_base_holdings(), "ring-1", _content())

	assert_true(plan.is_ok)


func test_an_unknown_instance_is_refused_with_its_code() -> void:
	var outcome := ItemDestruction.plan_item_destruction(
		_base_holdings(), "no-such-instance", _content()
	)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.ITEM_DESTROY_UNKNOWN_INSTANCE)


func test_destroying_removes_only_that_item() -> void:
	var holdings := _holdings({"ingot_copper": 5})

	var after := ItemDestruction.apply_item_destruction(holdings, "ring-1")

	assert_eq(after.active_grid.size(), 1)
	assert_eq(after.storage_grid.size(), 2, "locked-1 und der Stapel Kupferbarren")
	assert_eq(after.storage_grid[1].instance_id, "locked-1")
	assert_eq(
		SaveFixture.material_quantities(after, _content()),
		{"ingot_copper": 5},
		"es gibt nichts zurück"
	)


func test_destroying_an_item_of_the_active_grid_empties_it() -> void:
	var after := ItemDestruction.apply_item_destruction(_base_holdings(), "hat-1")

	assert_eq(after.active_grid.size(), 0)
	assert_eq(after.storage_grid.size(), 4, "zwei Stapel Barren, ring-1, locked-1")


func test_it_does_not_mutate_the_holdings_it_was_given() -> void:
	var holdings := _holdings({})

	ItemDestruction.apply_item_destruction(holdings, "hat-1")

	assert_eq(holdings.active_grid.size(), 1)
