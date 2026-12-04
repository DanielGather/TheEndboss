extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.1 und 6.2, Etappe 6): Eine Unterstützungs-Rune aus dem
# Lager und 1 Schwarzglut werden zu einer verderbten Rune mit genau einem von fünf Ausgängen
# (Zusatzbonus 40, Überladen 15, Umformung 10, Nichts 25, Zerbricht 10). Je Ausgang ein Test mit
# festem Seed (die Config lässt nur diesen Ausgang zu), die Verteilung über 10 000 Würfe und jeder
# Fehlercode. Die Boni wirken noch nicht.

const ROLLS: int = 10000
## Abstand der gemessenen Anteile von den Gewichten: rund drei Standardabweichungen bei 10 000
## Würfen (Ausgänge) bzw. rund 4 000 Bonus-Würfen (Gruppen).
const OUTCOME_TOLERANCE: float = 0.015
const GROUP_TOLERANCE: float = 0.025

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _holdings(materials: Dictionary[String, int]) -> ItemHoldings:
	return SaveFixture.holdings_with(materials, _content)


func _rng(seed_value: int = 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## Ein Inhalt, dessen Verderben nur diesen Ausgang kennt (alle anderen Gewichte 0).
func _content_forcing(result: RuneCorruption.Result) -> GameContent:
	var content := _content.duplicate() as GameContent
	content.runes = _content.runes.duplicate() as RuneCatalog
	var config := _content.runes.corruption.duplicate() as RuneCorruptionConfig
	var weight_names: Dictionary[RuneCorruption.Result, String] = {
		RuneCorruption.Result.BONUS: "bonus_weight",
		RuneCorruption.Result.OVERLOAD: "overload_weight",
		RuneCorruption.Result.TRANSFORM: "transform_weight",
		RuneCorruption.Result.NOTHING: "nothing_weight",
		RuneCorruption.Result.SHATTER: "shatter_weight",
	}
	for other in weight_names:
		config.set(weight_names[other], 1 if other == result else 0)
	content.runes.corruption = config
	return content


func _plan(
	result: RuneCorruption.Result, rune_item_id: String, materials: Dictionary[String, int]
) -> RuneCorruptionPlan:
	var plan := RuneCorruption.plan_corrupt(
		_holdings(materials),
		CorruptedRunes.create_empty(),
		rune_item_id,
		_content_forcing(result),
		_rng()
	)
	assert_true(plan.is_ok, plan.message)
	return plan as RuneCorruptionPlan


func test_a_bonus_makes_a_piece_of_the_same_rune_with_a_bonus_from_the_list() -> void:
	var plan := _plan(
		RuneCorruption.Result.BONUS, "rune_pierce_2", {"rune_pierce_2": 2, "black_ember": 3}
	)

	assert_eq(plan.roll.result, RuneCorruption.Result.BONUS)
	assert_eq(plan.instance_id, "corrupted-rune-0")
	var piece := plan.corrupted_runes_after.get_rune(plan.instance_id)
	assert_eq([piece.rune_id, piece.level], [&"pierce", 2])
	var bonus := _content.runes.corruption.get_bonus(piece.bonus_id)
	assert_not_null(bonus, String(piece.bonus_id))
	assert_true(bonus.fits_element(piece.bonus_element))
	assert_eq(plan.holdings_after.find_entry(plan.instance_id).item_id, "corrupted_rune_pierce_2")
	assert_eq(plan.holdings_after.count_of("rune_pierce_2"), 1)
	assert_eq(plan.holdings_after.count_of("black_ember"), 2)
	assert_eq(plan.corrupted_runes_after.next_rune_number, 1)


func test_overloading_raises_the_level_also_from_three_to_four() -> void:
	var from_three := _plan(
		RuneCorruption.Result.OVERLOAD, "rune_burst_3", {"rune_burst_3": 1, "black_ember": 1}
	)
	var from_one := _plan(
		RuneCorruption.Result.OVERLOAD, "rune_burst_1", {"rune_burst_1": 1, "black_ember": 1}
	)

	var piece := from_three.corrupted_runes_after.get_rune(from_three.instance_id)
	assert_eq([piece.rune_id, piece.level, piece.bonus_id], [&"burst", 4, &""])
	assert_eq(piece.level, _content.runes.config.max_item_level)
	assert_eq(
		from_three.holdings_after.find_entry(from_three.instance_id).item_id,
		"corrupted_rune_burst_4"
	)
	assert_eq(from_one.corrupted_runes_after.get_rune(from_one.instance_id).level, 2)


func test_transforming_makes_another_support_rune_of_the_same_level() -> void:
	var seen: Dictionary[StringName, bool] = {}
	for seed_value in 40:
		var plan := (
			RuneCorruption.plan_corrupt(
				_holdings({"rune_pierce_3": 1, "black_ember": 1}),
				CorruptedRunes.create_empty(),
				"rune_pierce_3",
				_content_forcing(RuneCorruption.Result.TRANSFORM),
				_rng(seed_value)
			)
			as RuneCorruptionPlan
		)
		var piece := plan.corrupted_runes_after.get_rune(plan.instance_id)
		assert_ne(piece.rune_id, &"pierce")
		assert_not_null(_content.runes.get_support_rune(piece.rune_id))
		assert_eq(piece.level, 3)
		assert_eq(
			plan.holdings_after.find_entry(plan.instance_id).item_id,
			CorruptedRuneItemDef.item_id_for(piece.rune_id, 3)
		)
		seen[piece.rune_id] = true
	assert_gt(seen.size(), 10, "gleich wahrscheinlich unter den übrigen Runen")


func test_nothing_makes_a_plain_corrupted_piece() -> void:
	var plan := _plan(
		RuneCorruption.Result.NOTHING,
		"rune_rapid_fire_1",
		{"rune_rapid_fire_1": 1, "black_ember": 1}
	)

	var piece := plan.corrupted_runes_after.get_rune(plan.instance_id)
	assert_eq([piece.rune_id, piece.level, piece.bonus_id], [&"rapid_fire", 1, &""])
	assert_eq(piece.bonus_element, Element.Kind.NONE)
	assert_eq(plan.holdings_after.count_of("black_ember"), 0)


func test_shattering_takes_rune_and_black_ember_and_leaves_no_piece() -> void:
	var plan := _plan(
		RuneCorruption.Result.SHATTER, "rune_pierce_3", {"rune_pierce_3": 1, "black_ember": 1}
	)

	assert_eq(plan.instance_id, "")
	assert_eq(plan.corrupted_runes_after.runes.size(), 0)
	assert_eq(plan.holdings_after.count_of("rune_pierce_3"), 0)
	assert_eq(plan.holdings_after.count_of("black_ember"), 0)
	for entry in plan.holdings_after.get_all_entries():
		assert_false(_content.get_item(entry.item_id) is CorruptedRuneItemDef)


func test_the_outcomes_follow_their_weights_over_ten_thousand_rolls() -> void:
	var config := _content.runes.corruption
	var rune := _content.runes.get_support_rune(&"pierce")
	var rng := _rng(2026)
	var counts: Dictionary[RuneCorruption.Result, int] = {}
	var bonus_counts: Dictionary[StringName, int] = {}
	for roll_index in ROLLS:
		var rolled := RuneCorruption.roll(rune, 2, _content, rng)
		counts[rolled.result] = counts.get(rolled.result, 0) + 1
		if rolled.result == RuneCorruption.Result.BONUS:
			bonus_counts[rolled.bonus_id] = bonus_counts.get(rolled.bonus_id, 0) + 1
	var total := float(
		(
			config.bonus_weight
			+ config.overload_weight
			+ config.transform_weight
			+ config.nothing_weight
			+ config.shatter_weight
		)
	)
	var expected: Dictionary[RuneCorruption.Result, float] = {
		RuneCorruption.Result.BONUS: config.bonus_weight / total,
		RuneCorruption.Result.OVERLOAD: config.overload_weight / total,
		RuneCorruption.Result.TRANSFORM: config.transform_weight / total,
		RuneCorruption.Result.NOTHING: config.nothing_weight / total,
		RuneCorruption.Result.SHATTER: config.shatter_weight / total,
	}
	for result in expected:
		var share: float = counts.get(result, 0) / float(ROLLS)
		assert_almost_eq(share, expected[result], OUTCOME_TOLERANCE, "Ausgang %d" % result)
	var double_edged := 0
	for bonus in config.bonuses:
		assert_gt(bonus_counts.get(bonus.id, 0), 0, "%s kommt vor" % bonus.id)
		if bonus.is_double_edged:
			double_edged += bonus_counts.get(bonus.id, 0)
	var bonus_total := counts[RuneCorruption.Result.BONUS]
	var expected_double_edged := (
		config.double_edged_bonus_weight
		/ (config.common_bonus_weight + config.double_edged_bonus_weight)
	)
	assert_almost_eq(
		double_edged / float(bonus_total), expected_double_edged, GROUP_TOLERANCE, "zweischneidig"
	)


func test_the_element_imprint_rolls_each_of_its_elements() -> void:
	var content := _content_forcing(RuneCorruption.Result.BONUS)
	var config := content.runes.corruption.duplicate() as RuneCorruptionConfig
	config.bonuses = (
		[_content.runes.corruption.get_bonus(&"element_imprint")] as Array[CorruptionBonusDef]
	)
	content.runes.corruption = config
	var rng := _rng(3)
	var seen: Dictionary[Element.Kind, bool] = {}
	for roll_index in 60:
		var rolled := RuneCorruption.roll(content.runes.get_support_rune(&"burst"), 1, content, rng)
		seen[rolled.bonus_element] = true
	assert_eq(seen.keys().size(), 3)
	assert_false(seen.has(Element.Kind.NONE))


func test_a_corrupted_piece_cannot_be_corrupted_again() -> void:
	var outcome := RuneCorruption.check_corrupt(
		_holdings({"black_ember": 1}), "corrupted_rune_pierce_3", _content
	)
	assert_eq(outcome.code, ErrorCodes.RUNE_ALREADY_CORRUPTED)


func test_only_support_runes_can_be_corrupted() -> void:
	var holdings := _holdings({"skill_rune_fireball": 2, "ingot_copper": 1, "black_ember": 1})
	for item_id: String in ["skill_rune_fireball", "ingot_copper", "nope"]:
		assert_eq(
			RuneCorruption.check_corrupt(holdings, item_id, _content).code,
			ErrorCodes.RUNE_CORRUPT_NOT_SUPPORT,
			item_id
		)


func test_the_rune_must_be_owned() -> void:
	assert_eq(
		RuneCorruption.check_corrupt(_holdings({"black_ember": 1}), "rune_pierce_1", _content).code,
		ErrorCodes.RUNE_NOT_OWNED
	)


func test_without_black_ember_nothing_is_rolled() -> void:
	var rng := _rng()
	var state_before := rng.state

	var outcome := RuneCorruption.plan_corrupt(
		_holdings({"rune_pierce_1": 1}),
		CorruptedRunes.create_empty(),
		"rune_pierce_1",
		_content,
		rng
	)

	assert_eq(outcome.code, ErrorCodes.RUNE_CORRUPT_NO_CURRENCY)
	assert_string_contains(outcome.message, "Schwarzglut")
	assert_eq(rng.state, state_before, "kein Wurf verbraucht")


## Das Lager ist voll: ein Stapel Runen und ein Stapel Schwarzglut vorn, sonst Ringe.
func _full_storage(rune_count: int, ember_count: int) -> ItemHoldings:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("stack-0", "rune_pierce_3", 0, 0, 0, false, rune_count),
		GridItemEntry.create("stack-1", "black_ember", 1, 0, 0, false, ember_count),
	]
	var grid_size := _content.inventory_grid_config.storage_grid_size
	for row in grid_size.y:
		for column in grid_size.x:
			if row == 0 and column < 2:
				continue
			storage.append(
				GridItemEntry.create("ring-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	return ItemHoldings.create([], storage, {}, 2)


func test_without_a_free_field_for_the_piece_nothing_happens_whatever_the_roll() -> void:
	for result: RuneCorruption.Result in [
		RuneCorruption.Result.NOTHING, RuneCorruption.Result.SHATTER
	]:
		var outcome := RuneCorruption.plan_corrupt(
			_full_storage(2, 2),
			CorruptedRunes.create_empty(),
			"rune_pierce_3",
			_content_forcing(result),
			_rng()
		)
		assert_eq(outcome.code, ErrorCodes.RUNE_CORRUPT_NO_SPACE, "Ausgang %d" % result)


func test_the_last_rune_of_a_stack_makes_room_for_the_piece() -> void:
	var plan := (
		RuneCorruption.plan_corrupt(
			_full_storage(1, 2),
			CorruptedRunes.create_empty(),
			"rune_pierce_3",
			_content_forcing(RuneCorruption.Result.NOTHING),
			_rng()
		)
		as RuneCorruptionPlan
	)

	assert_not_null(plan)
	assert_eq(plan.holdings_after.find_entry(plan.instance_id).get_position(), Vector2i(0, 0))


func test_a_corrupted_piece_cannot_be_merged() -> void:
	var outcome := RuneMerge.plan_merge(
		_holdings({"ingot_copper": 5}), "corrupted_rune_pierce_1", _content
	)
	assert_eq(outcome.code, ErrorCodes.RUNE_MERGE_CORRUPTED)
