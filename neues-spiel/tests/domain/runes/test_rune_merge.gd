extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 5.8, Etappe 5): Verschmelzen. 3 gleiche Unterstützungs-Runen
# einer Stufe werden 1 der nächsten; das kostet 1 Kupferbarren und gibt Juwelier-EP (`RuneConfig`).

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _holdings(materials: Dictionary[String, int]) -> ItemHoldings:
	return SaveFixture.holdings_with(materials, _content)


func test_three_equal_runes_become_one_of_the_next_level() -> void:
	var config := _content.runes.config
	var holdings := _holdings({"rune_pierce_1": 4, "ingot_copper": 2})

	var plan := RuneMerge.plan_merge(holdings, "rune_pierce_1", _content) as RuneMergePlan

	assert_not_null(plan)
	assert_eq(plan.result_item_id, "rune_pierce_2")
	assert_eq(plan.holdings_after.count_of("rune_pierce_1"), 4 - config.runes_per_merge)
	assert_eq(plan.holdings_after.count_of("rune_pierce_2"), 1)
	assert_eq(
		plan.holdings_after.count_of(config.merge_cost_item_id), 2 - config.merge_cost_quantity
	)
	assert_eq(plan.xp_reward, config.merge_xp_reward)
	assert_eq(config.runes_per_merge, 3)
	assert_eq(config.merge_cost_quantity, 1)
	assert_eq(holdings.count_of("rune_pierce_1"), 4, "der Eingang bleibt unverändert")


func test_too_few_runes_or_no_support_rune_cannot_be_merged() -> void:
	var holdings := _holdings({"rune_pierce_1": 2, "skill_rune_fireball": 3, "ingot_copper": 5})

	for item_id: String in ["rune_pierce_1", "skill_rune_fireball", "ingot_copper", "nope"]:
		assert_eq(
			RuneMerge.plan_merge(holdings, item_id, _content).code,
			ErrorCodes.RUNE_MERGE_NOT_POSSIBLE,
			item_id
		)


func test_the_highest_level_cannot_be_merged() -> void:
	var holdings := _holdings({"rune_pierce_3": 3, "ingot_copper": 5})

	assert_eq(
		RuneMerge.plan_merge(holdings, "rune_pierce_3", _content).code,
		ErrorCodes.RUNE_MERGE_TOP_LEVEL
	)


func test_merging_needs_its_ingot() -> void:
	var holdings := _holdings({"rune_pierce_1": 3})

	assert_eq(
		RuneMerge.plan_merge(holdings, "rune_pierce_1", _content).code,
		ErrorCodes.RUNE_MERGE_MISSING_MATERIALS
	)


func test_without_space_for_the_new_rune_nothing_happens() -> void:
	# Das Lager ist voll bis auf die Stapel: Runen (4, es bleibt eine liegen) und Barren (2).
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("stack-0", "rune_pierce_1", 0, 0, 0, false, 4),
		GridItemEntry.create("stack-1", "ingot_copper", 1, 0, 0, false, 2),
	]
	var grid_size := _content.inventory_grid_config.storage_grid_size
	for row in grid_size.y:
		for column in grid_size.x:
			if row == 0 and column < 2:
				continue
			storage.append(
				GridItemEntry.create("ring-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	var full := ItemHoldings.create([], storage, {}, 2)

	assert_eq(
		RuneMerge.plan_merge(full, "rune_pierce_1", _content).code, ErrorCodes.RUNE_MERGE_NO_SPACE
	)
