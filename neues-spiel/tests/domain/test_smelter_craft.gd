extends GutTest

# Neu (PRD Inventar 5.2): `SmelterCraft.smelt`, das Schmelzen im Ofen. Erwartete Werte von Hand aus
# den Rezepten (Kupfer: 10 Erz -> 1 Barren, +10 XP, Level 1; Eisen: 1 Erz -> 1 Barren, +30 XP,
# Level 10) und aus der `SmelterConfig` (Glutkohle: 3 Erz weniger, 1 Kohle je Barren, also 7 Erz).
# Skill-Kurve des Schmelzens: 50 XP für Level 2.

const ORE := "raw_ore_copper"
const INGOT := "ingot_copper"
const COAL := "glow_coal"
const FULL_OUTPUT: Array = [
	[INGOT, 20], [INGOT, 20], [INGOT, 20], [INGOT, 20], [INGOT, 20], [INGOT, 20]
]

var _content: GameContent


func before_all() -> void:
	_content = SmelterFixture.content()


func _smelt(state: CraftingState, max_ingots: int = 1000) -> Outcome:
	return SmelterCraft.smelt(state, SmelterFixture.STATION_ID, max_ingots, _content)


func _result_holdings(outcome: Outcome) -> ItemHoldings:
	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s" % outcome.code)
	return (outcome as SmeltResult).state.holdings


func test_ten_ore_make_one_ingot_in_the_output_and_nothing_stays_in_the_input() -> void:
	var outcome := _smelt(SmelterFixture.state([[ORE, 10]]))

	var holdings := _result_holdings(outcome)
	assert_eq((outcome as SmeltResult).ingots_made, 1)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.OUTPUT_ID, INGOT), 1)
	assert_eq(holdings.get_container_entries(SmelterFixture.INPUT_ID).size(), 0)


func test_the_xp_of_the_recipe_is_booked_for_every_ingot() -> void:
	var outcome := _smelt(SmelterFixture.state([[ORE, 30]]))

	var progress := (outcome as SmeltResult).state.skills.smelting
	assert_eq(progress.level, 1)
	assert_eq(progress.xp, 30)


func test_enough_xp_levels_the_smelting_up_and_reports_it() -> void:
	var outcome := _smelt(SmelterFixture.state([[ORE, 50]]))

	var smelt_result := outcome as SmeltResult
	assert_eq(smelt_result.state.skills.smelting.level, 2, "5 Barren = 50 XP")
	var crafted_events := 0
	var level_ups := 0
	for game_event in smelt_result.events:
		if game_event.kind == GameEvent.Kind.CRAFTED:
			crafted_events += 1
		if game_event.kind == GameEvent.Kind.LEVEL_UP:
			level_ups += 1
	assert_eq(crafted_events, 5)
	assert_eq(level_ups, 1)


func test_with_coal_an_ingot_costs_seven_ore_and_one_coal() -> void:
	var outcome := _smelt(SmelterFixture.state([[ORE, 57]], [[COAL, 2]]))

	var holdings := _result_holdings(outcome)
	assert_eq((outcome as SmeltResult).ingots_made, 6, "2 mit Kohle (14 Erz), 4 ohne (40 Erz)")
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.INPUT_ID, ORE), 3)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.ADDITIVE_ID, COAL), 0)


func test_the_limit_of_ingots_is_respected() -> void:
	var outcome := _smelt(SmelterFixture.state([[ORE, 57]]), 1)

	assert_eq((outcome as SmeltResult).ingots_made, 1)
	assert_eq(
		SmelterFixture.count_in(
			(outcome as SmeltResult).state.holdings, SmelterFixture.INPUT_ID, ORE
		),
		47
	)


func test_coal_is_not_used_when_it_saves_no_ore() -> void:
	# Mithril kostet 1 Erz je Barren: Die Kohle spart nichts und bleibt liegen.
	var outcome := _smelt(SmelterFixture.state([["raw_ore_mithril", 2]], [[COAL, 2]], [], {}, 20))

	var holdings := _result_holdings(outcome)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.ADDITIVE_ID, COAL), 2)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.OUTPUT_ID, "ingot_mithril"), 2)


func test_coal_saves_iron_ore_like_copper_ore() -> void:
	# Wunsch von Daniel (20.11.2026): 10 Eisenerz je Barren, mit Glutkohle 7. 20 Erz und 2 Kohle:
	# zwei Barren zu je 7 Erz, 6 Erz bleiben (zu wenig für einen dritten ohne Kohle).
	var outcome := _smelt(SmelterFixture.state([["raw_ore_iron", 20]], [[COAL, 2]], [], {}, 10))

	var holdings := _result_holdings(outcome)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.OUTPUT_ID, "ingot_iron"), 2)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.INPUT_ID, "raw_ore_iron"), 6)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.ADDITIVE_ID, COAL), 0)


func test_iron_ore_needs_its_level_and_copper_is_smelted_around_it() -> void:
	var blocked := _smelt(SmelterFixture.state([["raw_ore_iron", 10]]))
	assert_false(blocked.is_ok)
	assert_eq(blocked.code, ErrorCodes.RECIPE_LEVEL_TOO_LOW)

	var mixed := _smelt(SmelterFixture.state([["raw_ore_iron", 10], [ORE, 10]]))
	var holdings := _result_holdings(mixed)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.OUTPUT_ID, INGOT), 1)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.INPUT_ID, "raw_ore_iron"), 10)


func test_less_than_the_price_of_an_ingot_gives_nothing_to_smelt() -> void:
	var outcome := _smelt(SmelterFixture.state([[ORE, 9]]))

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMELTER_NOTHING_TO_SMELT)


func test_an_empty_furnace_has_nothing_to_smelt() -> void:
	assert_eq(_smelt(SmelterFixture.state()).code, ErrorCodes.SMELTER_NOTHING_TO_SMELT)


func test_a_full_output_stops_the_smelting_with_the_reason() -> void:
	# Fünf volle Stapel (je 20) und ein Stapel mit 19: Es passt genau ein Barren hinein.
	var output: Array = [
		[INGOT, 20], [INGOT, 20], [INGOT, 20], [INGOT, 20], [INGOT, 20], [INGOT, 19]
	]

	var outcome := _smelt(SmelterFixture.state([[ORE, 30]], [], output))

	var smelt_result := outcome as SmeltResult
	assert_eq(smelt_result.ingots_made, 1)
	assert_eq(smelt_result.stop_code, ErrorCodes.SMELTER_OUTPUT_FULL)
	assert_eq(
		SmelterFixture.count_in(smelt_result.state.holdings, SmelterFixture.INPUT_ID, ORE),
		20,
		"nur der eine Barren hat Erz gekostet"
	)


func test_an_output_that_is_full_from_the_start_is_a_failure_and_costs_nothing() -> void:
	var outcome := _smelt(SmelterFixture.state([[ORE, 30]], [], FULL_OUTPUT))

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMELTER_OUTPUT_FULL)


func test_the_ingots_fill_up_an_existing_stack_first() -> void:
	var outcome := _smelt(SmelterFixture.state([[ORE, 20]], [], [[INGOT, 5]]))

	var output := _result_holdings(outcome).get_container_entries(SmelterFixture.OUTPUT_ID)
	assert_eq(output.size(), 1)
	assert_eq(output[0].count, 7)


func test_the_given_state_stays_unchanged() -> void:
	var state := SmelterFixture.state([[ORE, 10]])

	_smelt(state)

	assert_eq(SmelterFixture.count_in(state.holdings, SmelterFixture.INPUT_ID, ORE), 10)
	assert_eq(state.skills.smelting.xp, 0)


func test_a_station_that_is_not_in_the_storage_is_unknown() -> void:
	var state := SmelterFixture.state([[ORE, 10]])

	var outcome := SmelterCraft.smelt(state, "no-such-station", 5, _content)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMELTER_UNKNOWN_STATION)


func test_an_item_that_is_no_station_is_unknown() -> void:
	var state := SmelterFixture.state([[ORE, 10]], [], [], {ORE: 5})
	var ore_stack_id := state.holdings.storage_grid[1].instance_id

	var outcome := SmelterCraft.smelt(state, ore_stack_id, 5, _content)

	assert_eq(outcome.code, ErrorCodes.SMELTER_UNKNOWN_STATION)


func test_material_in_the_furnace_does_not_count_for_other_crafts() -> void:
	var holdings := SmelterFixture.holdings([[ORE, 30]], [[COAL, 2]], [[INGOT, 4]], {ORE: 7})

	assert_eq(holdings.count_of(ORE), 7)
	assert_eq(holdings.count_of(INGOT), 0)
	assert_eq(holdings.count_of(COAL), 0)
	assert_eq(holdings.get_quantities().get(ORE), 7)
	assert_false(holdings.get_quantities().has(COAL))
