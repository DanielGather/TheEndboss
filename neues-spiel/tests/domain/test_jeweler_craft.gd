extends GutTest

# Neu (PRD Inventar 5.5): `JewelerCraft.craft`, das Herstellen in der Juwelier-Station. Erwartete
# Werte von Hand aus den Rezepten (Kupferring: 2 Kupferbarren, +10 XP, Level 1; Riegel:
# 20 Kupferbarren, Level 5, +60 XP). Die Qualität prüft ein erzwungener Wurf (`forced_roll`), damit
# kein Zufall im Test steckt; die Regeln des Wurfs selbst prüfen die Tests von `JewelcraftingCraft`.

const RING_RECIPE := "craft_copper_ring"
const FRAME_RECIPE := "craft_copper_bar_frame"
const INGOT := "ingot_copper"

var _content: GameContent


func before_all() -> void:
	_content = JewelerFixture.content()


func _craft(
	state: CraftingState, recipe_id: String = RING_RECIPE, forced_roll: QualityRollResult = null
) -> Outcome:
	return JewelerCraft.craft(
		state,
		JewelerFixture.STATION_ID,
		recipe_id,
		RandomNumberGenerator.new(),
		_content,
		forced_roll
	)


# Ergebnis


func test_the_ring_lands_in_the_output_and_the_ingots_leave_the_input() -> void:
	var outcome := _craft(JewelerFixture.state([[INGOT, 7]])) as JewelerResult

	assert_true(outcome.is_ok)
	var holdings := outcome.state.holdings
	var output := holdings.get_container_entries(JewelerFixture.OUTPUT_ID)
	assert_eq(output.size(), 1)
	assert_eq(output[0].item_id, "copper_ring")
	assert_eq(output[0].instance_id, "crafted-0")
	assert_eq(JewelerFixture.count_in(holdings, JewelerFixture.INPUT_ID, INGOT), 5)


func test_xp_and_the_crafted_counter_are_booked_like_in_the_old_jeweler() -> void:
	var outcome := _craft(JewelerFixture.state([[INGOT, 2]])) as JewelerResult

	assert_eq(outcome.state.skills.jewelcrafting.xp, 10)
	assert_eq(outcome.state.account_stats.equipment_crafted_count, 1)
	assert_eq(outcome.events[0].kind, GameEvent.Kind.CRAFTED)


func test_the_next_piece_gets_the_next_instance_id() -> void:
	var first := _craft(JewelerFixture.state([[INGOT, 6]])) as JewelerResult

	var second := _craft(first.state) as JewelerResult

	assert_eq(second.instance_id, "crafted-1")


func test_the_given_state_stays_unchanged() -> void:
	var state := JewelerFixture.state([[INGOT, 2]])

	_craft(state)

	assert_eq(JewelerFixture.count_in(state.holdings, JewelerFixture.INPUT_ID, INGOT), 2)
	assert_eq(state.skills.jewelcrafting.xp, 0)


func test_the_ingots_in_the_storage_do_not_count() -> void:
	var outcome := _craft(JewelerFixture.state([], [], {INGOT: 10}))

	assert_eq(outcome.code, ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS)


# Qualität


func test_a_ring_gets_the_rolled_quality_and_artwork_effect() -> void:
	var roll := QualityRollResult.create(ItemQuality.Tier.ARTWORK, "crit_ember", 0)

	var outcome := _craft(JewelerFixture.state([[INGOT, 2]]), RING_RECIPE, roll) as JewelerResult

	assert_eq(outcome.tier, ItemQuality.Tier.ARTWORK)
	assert_eq(outcome.effect_id, "crit_ember")
	assert_eq(outcome.state.item_qualities[outcome.instance_id], ItemQuality.Tier.ARTWORK)


func test_a_frame_never_gets_a_quality() -> void:
	var roll := QualityRollResult.create(ItemQuality.Tier.MASTERWORK, "", 0)

	var outcome := (
		_craft(JewelerFixture.state([[INGOT, 20]], [], {}, 5), FRAME_RECIPE, roll) as JewelerResult
	)

	assert_eq(outcome.tier, ItemQuality.Tier.NORMAL)
	assert_false(outcome.state.item_qualities.has(outcome.instance_id))
	assert_eq(outcome.state.skills.jewelcrafting.xp, _xp_at_level_5() + 60)


func _xp_at_level_5() -> int:
	return _content.get_level_curve(Skills.SkillType.JEWELCRAFTING).xp_to_reach_level(5)


# Fehler


func test_too_few_ingots_in_the_station_is_refused() -> void:
	var outcome := _craft(JewelerFixture.state([[INGOT, 1]]))

	assert_eq(outcome.code, ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS)


func test_a_recipe_above_the_level_is_refused() -> void:
	var outcome := _craft(JewelerFixture.state([[INGOT, 20]]), FRAME_RECIPE)

	assert_eq(outcome.code, ErrorCodes.JEWELCRAFTING_LEVEL_TOO_LOW)


func test_an_unknown_recipe_is_refused() -> void:
	assert_eq(_craft(JewelerFixture.state(), "nope").code, ErrorCodes.JEWELCRAFTING_UNKNOWN_RECIPE)


func test_a_full_output_is_refused_and_costs_nothing() -> void:
	var rings: Array = []
	for ring_index in 42:
		rings.append(["copper_ring", 1])
	var state := JewelerFixture.state([[INGOT, 2]], rings)

	var outcome := _craft(state)

	assert_eq(outcome.code, ErrorCodes.JEWELER_OUTPUT_FULL)
	assert_eq(JewelerFixture.count_in(state.holdings, JewelerFixture.INPUT_ID, INGOT), 2)


func test_an_unknown_station_is_refused() -> void:
	var outcome := JewelerCraft.craft(
		JewelerFixture.state([[INGOT, 2]]),
		"nope",
		RING_RECIPE,
		RandomNumberGenerator.new(),
		_content
	)

	assert_eq(outcome.code, ErrorCodes.JEWELER_UNKNOWN_STATION)


func test_a_forge_is_no_jeweler() -> void:
	var state := ForgeFixture.state([[INGOT, 2]])

	var outcome := JewelerCraft.craft(
		state, ForgeFixture.STATION_ID, RING_RECIPE, RandomNumberGenerator.new(), _content
	)

	assert_eq(outcome.code, ErrorCodes.JEWELER_UNKNOWN_STATION)
