extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 5.1, Etappe 3): Eine Unterstützungs-Rune ab Stufe 3 aus
# dem Lager wird zu Schwarzglut (`BlackEmberConfig`: ab Stufe 3, je Rune 1). Niedrigere Stufen
# lassen sich nicht zerlegen (RUNE_DISMANTLE_LEVEL_TOO_LOW).

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _holdings(materials: Dictionary[String, int]) -> ItemHoldings:
	return SaveFixture.holdings_with(materials, _content)


func test_a_level_three_rune_becomes_black_ember() -> void:
	var config := _content.runes.black_ember
	var holdings := _holdings({"rune_pierce_3": 2, "black_ember": 1})

	var plan := (
		RuneDismantle.plan_dismantle(holdings, "rune_pierce_3", _content) as RuneDismantlePlan
	)

	assert_not_null(plan)
	assert_eq(plan.holdings_after.count_of("rune_pierce_3"), 1)
	assert_eq(plan.holdings_after.count_of("black_ember"), 1 + config.dismantle_quantity)
	assert_eq(plan.holdings_after.count_of("black_ember"), 2)
	assert_eq([plan.result_item_id, plan.result_quantity], ["black_ember", 1])
	assert_eq(holdings.count_of("rune_pierce_3"), 2, "der Eingang bleibt unverändert")


func test_lower_levels_cannot_be_dismantled() -> void:
	var holdings := _holdings({"rune_pierce_1": 1, "rune_pierce_2": 1})

	for item_id: String in ["rune_pierce_1", "rune_pierce_2"]:
		var outcome := RuneDismantle.plan_dismantle(holdings, item_id, _content)
		assert_eq(outcome.code, ErrorCodes.RUNE_DISMANTLE_LEVEL_TOO_LOW, item_id)
		assert_string_contains(outcome.message, "Stufe 3")


func test_only_an_owned_support_rune_can_be_dismantled() -> void:
	var holdings := _holdings({"skill_rune_fireball": 2, "ingot_copper": 5})

	for item_id: String in ["skill_rune_fireball", "ingot_copper", "rune_burst_3", "nope"]:
		assert_eq(
			RuneDismantle.plan_dismantle(holdings, item_id, _content).code,
			ErrorCodes.RUNE_DISMANTLE_NOT_POSSIBLE,
			item_id
		)


func test_without_space_for_the_black_ember_nothing_happens() -> void:
	# Das Lager ist voll: ein Stapel mit zwei Runen (es bleibt eine liegen), sonst Ringe.
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("stack-0", "rune_pierce_3", 0, 0, 0, false, 2),
	]
	var grid_size := _content.inventory_grid_config.storage_grid_size
	for row in grid_size.y:
		for column in grid_size.x:
			if row == 0 and column == 0:
				continue
			storage.append(
				GridItemEntry.create("ring-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	var full := ItemHoldings.create([], storage, {}, 1)

	assert_eq(
		RuneDismantle.plan_dismantle(full, "rune_pierce_3", _content).code,
		ErrorCodes.RUNE_DISMANTLE_NO_SPACE
	)


func test_the_last_rune_of_a_stack_makes_room_for_the_black_ember() -> void:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("stack-0", "rune_pierce_3", 0, 0, 0, false, 1),
	]
	var grid_size := _content.inventory_grid_config.storage_grid_size
	for row in grid_size.y:
		for column in grid_size.x:
			if row == 0 and column == 0:
				continue
			storage.append(
				GridItemEntry.create("ring-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	var full := ItemHoldings.create([], storage, {}, 1)

	var plan := RuneDismantle.plan_dismantle(full, "rune_pierce_3", _content) as RuneDismantlePlan

	assert_not_null(plan)
	assert_eq(plan.holdings_after.count_of("black_ember"), 1)
