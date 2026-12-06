extends GutTest

# Neu (PRD Inventar 5.5): `JewelerCraft.craft`, das Herstellen in der Juwelier-Station. Erwartete
# Werte von Hand aus den Rezepten (Fassung: 10 Kupferbarren; Riegel:
# 20 Kupferbarren; beide frei, ohne XP). Seit dem Abbau des Schmucks (06.12.2026) stellt der
# Juwelier
# nur noch Rahmen her; ein Rahmen bekommt nie eine Qualität, auch keine erzwungene (`forced_roll`).

const SETTING_RECIPE := "craft_copper_setting_frame"
const BAR_RECIPE := "craft_copper_bar_frame"
const INGOT := "ingot_copper"

var _content: GameContent


func before_all() -> void:
	_content = JewelerFixture.content()


func _craft(
	state: CraftingState, recipe_id: String = SETTING_RECIPE, forced_roll: QualityRollResult = null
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


func test_the_frame_lands_in_the_output_and_the_ingots_leave_the_input() -> void:
	var outcome := _craft(JewelerFixture.state([[INGOT, 17]])) as JewelerResult

	assert_true(outcome.is_ok)
	var holdings := outcome.state.holdings
	var output := holdings.get_container_entries(JewelerFixture.OUTPUT_ID)
	assert_eq(output.size(), 1)
	assert_eq(output[0].item_id, "copper_setting_frame")
	assert_eq(output[0].instance_id, "crafted-0")
	assert_eq(JewelerFixture.count_in(holdings, JewelerFixture.INPUT_ID, INGOT), 7)


func test_the_crafted_counter_and_one_event_are_booked_like_in_the_old_jeweler() -> void:
	var outcome := _craft(JewelerFixture.state([[INGOT, 10]])) as JewelerResult

	assert_eq(outcome.state.account_stats.equipment_crafted_count, 1)
	assert_eq(outcome.events.size(), 1)
	assert_eq(outcome.events[0].kind, GameEvent.Kind.CRAFTED)
	assert_eq(outcome.events[0].message, "+1x copper_setting_frame")


func test_the_next_piece_gets_the_next_instance_id() -> void:
	var first := _craft(JewelerFixture.state([[INGOT, 20]])) as JewelerResult

	var second := _craft(first.state) as JewelerResult

	assert_eq(second.instance_id, "crafted-1")


func test_the_given_state_stays_unchanged() -> void:
	var state := JewelerFixture.state([[INGOT, 10]])

	_craft(state)

	assert_eq(JewelerFixture.count_in(state.holdings, JewelerFixture.INPUT_ID, INGOT), 10)


func test_the_ingots_in_the_storage_do_not_count() -> void:
	var outcome := _craft(JewelerFixture.state([], [], {INGOT: 10}))

	assert_eq(outcome.code, ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS)


# Qualität


func test_a_frame_never_gets_a_quality() -> void:
	var roll := QualityRollResult.create(ItemQuality.Tier.MASTERWORK, "", 0)

	var outcome := _craft(JewelerFixture.state([[INGOT, 20]]), BAR_RECIPE, roll) as JewelerResult

	assert_eq(outcome.tier, ItemQuality.Tier.NORMAL)
	assert_false(outcome.state.item_qualities.has(outcome.instance_id))


# Fehler


func test_too_few_ingots_in_the_station_is_refused() -> void:
	var outcome := _craft(JewelerFixture.state([[INGOT, 9]]))

	assert_eq(outcome.code, ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS)


func test_a_locked_recipe_is_refused_before_the_ingots_are_checked() -> void:
	var content := _content.duplicate() as GameContent
	var locked := (
		_content.get_jewelcrafting_recipe(BAR_RECIPE).duplicate() as JewelcraftingRecipeDef
	)
	locked.is_locked = true
	content.jewelcrafting_recipes = [locked] as Array[JewelcraftingRecipeDef]

	var outcome := JewelerCraft.craft(
		JewelerFixture.state(),
		JewelerFixture.STATION_ID,
		BAR_RECIPE,
		RandomNumberGenerator.new(),
		content
	)

	assert_eq(outcome.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(outcome.message, "Noch nicht verfügbar.")


func test_an_unknown_recipe_is_refused() -> void:
	assert_eq(_craft(JewelerFixture.state(), "nope").code, ErrorCodes.JEWELCRAFTING_UNKNOWN_RECIPE)


func test_a_full_output_is_refused_and_costs_nothing() -> void:
	# Das Fertig-Fach (7 x 6) ist mit 42 Ringen (je ein Feld) belegt.
	var rings: Array = []
	for ring_index in 42:
		rings.append(["warlock_ring", 1])
	var state := JewelerFixture.state([[INGOT, 10]], rings)

	var outcome := _craft(state)

	assert_eq(outcome.code, ErrorCodes.JEWELER_OUTPUT_FULL)
	assert_eq(JewelerFixture.count_in(state.holdings, JewelerFixture.INPUT_ID, INGOT), 10)


func test_an_unknown_station_is_refused() -> void:
	var outcome := JewelerCraft.craft(
		JewelerFixture.state([[INGOT, 10]]),
		"nope",
		SETTING_RECIPE,
		RandomNumberGenerator.new(),
		_content
	)

	assert_eq(outcome.code, ErrorCodes.JEWELER_UNKNOWN_STATION)


func test_a_forge_is_no_jeweler() -> void:
	var state := ForgeFixture.state([[INGOT, 10]])

	var outcome := JewelerCraft.craft(
		state, ForgeFixture.STATION_ID, SETTING_RECIPE, RandomNumberGenerator.new(), _content
	)

	assert_eq(outcome.code, ErrorCodes.JEWELER_UNKNOWN_STATION)
