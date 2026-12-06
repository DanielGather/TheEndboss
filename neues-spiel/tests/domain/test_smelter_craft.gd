extends GutTest

# Neu (PRD Inventar 5.2): `SmelterCraft.smelt`, das Schmelzen im Ofen. Erwartete Werte von Hand aus
# den Rezepten (Kupfer: 10 Erz -> 1 Barren, frei; Eisen: 10 Erz -> 1 Barren, ab Krypta Stufe 1;
# Mithril: 1 Erz -> 1 Barren, im Spiel noch gesperrt) und aus der `SmelterConfig` (Glutkohle: 3 Erz
# weniger, 1 Kohle je Barren, also 7 Erz). XP gibt es nicht mehr (Daniel, 06.12.2026).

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


func test_every_ingot_reports_one_crafted_event_and_nothing_else() -> void:
	var outcome := _smelt(SmelterFixture.state([[ORE, 50]]))

	var smelt_result := outcome as SmeltResult
	assert_eq(smelt_result.ingots_made, 5)
	assert_eq(smelt_result.events.size(), 5)
	for game_event in smelt_result.events:
		assert_eq(game_event.kind, GameEvent.Kind.CRAFTED)
		assert_eq(game_event.message, "+1x ingot_copper")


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
	# Mithril kostet 1 Erz je Barren: Die Kohle spart nichts und bleibt liegen. Im Spiel ist das
	# Rezept noch gesperrt; hier steht es in einem Inhalt, in dem es frei ist.
	var content := _content.duplicate() as GameContent
	var mithril := (
		_content.get_smelting_recipe("smelt_ingot_mithril").duplicate() as SmeltingRecipeDef
	)
	mithril.is_locked = false
	content.smelting_recipes = [mithril] as Array[SmeltingRecipeDef]
	var outcome := SmelterCraft.smelt(
		SmelterFixture.state([["raw_ore_mithril", 2]], [[COAL, 2]]),
		SmelterFixture.STATION_ID,
		1000,
		content
	)

	var holdings := _result_holdings(outcome)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.ADDITIVE_ID, COAL), 2)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.OUTPUT_ID, "ingot_mithril"), 2)


func test_coal_saves_iron_ore_like_copper_ore() -> void:
	# Wunsch von Daniel (20.11.2026): 10 Eisenerz je Barren, mit Glutkohle 7. 20 Erz und 2 Kohle:
	# zwei Barren zu je 7 Erz, 6 Erz bleiben (zu wenig für einen dritten ohne Kohle).
	var outcome := _smelt(
		SmelterFixture.state(
			[["raw_ore_iron", 20]], [[COAL, 2]], [], {}, SmeltingFixture.crypt_cleared(1)
		)
	)

	var holdings := _result_holdings(outcome)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.OUTPUT_ID, "ingot_iron"), 2)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.INPUT_ID, "raw_ore_iron"), 6)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.ADDITIVE_ID, COAL), 0)


func test_iron_ore_needs_its_unlock_and_copper_is_smelted_around_it() -> void:
	var blocked := _smelt(SmelterFixture.state([["raw_ore_iron", 10]]))
	assert_false(blocked.is_ok)
	assert_eq(blocked.code, ErrorCodes.RECIPE_LOCKED)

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
