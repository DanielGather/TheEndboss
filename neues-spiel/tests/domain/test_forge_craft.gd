extends GutTest

# Neu (PRD Inventar 5.3): `ForgeCraft.forge`, das Schmieden in der Schmiede-Station. Erwartete Werte
# von Hand aus den Rezepten (Kupferhut, +30 XP; Kupferstiefel: 2 Kupferbarren; alle
# Level 1) und aus der `ForgeConfig` des PRD (ohne Zusatz 75/20/5/0/0 %, Knochen
# 30/35/25/10/0 %, Geisteressenz 19/35/30/15/1 %). Die Qualität prüfen Tests mit festen Chancen
# (`ForgeFixture.content_with_fixed_chances`), damit kein Zufall im Test steckt.

const HAT_RECIPE := "craft_iron_hat"
const BOOTS_RECIPE := "craft_copper_boots"
const INGOT := "ingot_copper"
const BONE_DUST := "bone_dust"

var _content: GameContent


func before_all() -> void:
	_content = ForgeFixture.content()


func _forge(
	state: CraftingState,
	recipe_id: String = HAT_RECIPE,
	additive_id: String = "",
	content: GameContent = null
) -> Outcome:
	var used_content := _content if content == null else content
	return ForgeCraft.forge(
		state,
		ForgeFixture.STATION_ID,
		recipe_id,
		additive_id,
		RandomNumberGenerator.new(),
		used_content
	)


func _result_holdings(outcome: Outcome) -> ItemHoldings:
	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s" % outcome.code)
	return (outcome as ForgeResult).state.holdings


# Ergebnis


func test_the_piece_lands_in_the_output_and_the_ingots_leave_the_input() -> void:
	var outcome := _forge(ForgeFixture.state([[INGOT, 7]]))

	var holdings := _result_holdings(outcome)
	var output := holdings.get_container_entries(ForgeFixture.OUTPUT_ID)
	assert_eq(output.size(), 1)
	assert_eq(output[0].item_id, "iron_hat")
	assert_eq(output[0].instance_id, "crafted-0")
	assert_eq(ForgeFixture.count_in(holdings, ForgeFixture.INPUT_ID, INGOT), 4)


func test_xp_and_the_crafted_counter_are_booked_like_in_the_old_smithing() -> void:
	var outcome := _forge(ForgeFixture.state([[INGOT, 3]])) as ForgeResult

	assert_eq(outcome.state.skills.smithing.xp, 30)
	assert_eq(outcome.state.account_stats.equipment_crafted_count, 1)
	assert_eq(outcome.events[0].kind, GameEvent.Kind.CRAFTED)


func test_the_next_piece_gets_the_next_instance_id() -> void:
	var first := _forge(ForgeFixture.state([[INGOT, 10]])) as ForgeResult

	var second := _forge(first.state, BOOTS_RECIPE) as ForgeResult

	assert_eq(second.instance_id, "crafted-1")


func test_the_given_state_stays_unchanged() -> void:
	var state := ForgeFixture.state([[INGOT, 3]])

	_forge(state)

	assert_eq(ForgeFixture.count_in(state.holdings, ForgeFixture.INPUT_ID, INGOT), 3)
	assert_eq(state.skills.smithing.xp, 0)


func test_the_ingots_in_the_storage_do_not_count() -> void:
	var outcome := _forge(ForgeFixture.state([], [], [], {INGOT: 10}))

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMITHING_MISSING_MATERIALS)


# Qualität


func test_without_an_additive_the_fixed_chance_decides() -> void:
	var fixed_content := ForgeFixture.content_with_fixed_chances()

	var outcome := _forge(ForgeFixture.state([[INGOT, 3]]), HAT_RECIPE, "", fixed_content)

	var forge_result := outcome as ForgeResult
	assert_eq(forge_result.tier, ItemQuality.Tier.GOOD)
	assert_eq(forge_result.state.item_qualities[forge_result.instance_id], ItemQuality.Tier.GOOD)


func test_an_additive_uses_up_one_piece_and_changes_the_chances() -> void:
	var fixed_content := ForgeFixture.content_with_fixed_chances()
	# PRD Essenzen 4: Der Zusatz kommt aus Taschen und Lager, nicht mehr aus einem Fach.
	var state := ForgeFixture.state([[INGOT, 3]], [], [], {BONE_DUST: 2})

	var outcome := _forge(state, HAT_RECIPE, BONE_DUST, fixed_content)

	var forge_result := outcome as ForgeResult
	assert_eq(forge_result.tier, ItemQuality.Tier.ARTWORK)
	assert_eq(forge_result.state.holdings.count_of(BONE_DUST), 1)
	# PRD Schmiede-Kunstwerke 2: Ein Kunstwerk zieht seinen Effekt aus dem Pool der Schmiede.
	var effect_id: String = forge_result.state.item_artwork_effects[forge_result.instance_id]
	assert_not_null(fixed_content.forge_artwork_effect_pool.get_effect(effect_id))


func test_a_normal_piece_gets_no_entry_in_the_qualities() -> void:
	var fixed_content := ForgeFixture.content_with_fixed_chances()
	var state := ForgeFixture.state([[INGOT, 3]], [], [], {"spirit_essence": 1})

	var forge_result := _forge(state, HAT_RECIPE, "spirit_essence", fixed_content) as ForgeResult

	assert_eq(forge_result.tier, ItemQuality.Tier.NORMAL)
	assert_false(forge_result.state.item_qualities.has(forge_result.instance_id))


func test_the_real_chances_are_the_ones_of_the_prd() -> void:
	var config := _content.forge_config
	var expectations: Dictionary[String, Array] = {
		"": [0.2, 0.05, 0.0, 0.0],
		"bone_dust": [0.35, 0.25, 0.1, 0.0],
		"spirit_essence": [0.35, 0.3, 0.15, 0.01],
	}
	for additive_id in expectations:
		var chances := ForgeCraft.get_chances(config, additive_id)
		var expected: Array = expectations[additive_id]
		assert_almost_eq(chances[ItemQuality.Tier.GOOD], expected[0], 0.0001, additive_id)
		assert_almost_eq(chances[ItemQuality.Tier.FINE], expected[1], 0.0001, additive_id)
		assert_almost_eq(chances[ItemQuality.Tier.MASTERWORK], expected[2], 0.0001, additive_id)
		assert_almost_eq(chances[ItemQuality.Tier.ARTWORK], expected[3], 0.0001, additive_id)


func test_an_unknown_additive_has_no_chances() -> void:
	assert_eq(ForgeCraft.get_chances(_content.forge_config, "nope").size(), 0)


# Fehler


func test_too_few_ingots_in_the_forge_is_refused() -> void:
	var outcome := _forge(ForgeFixture.state([[INGOT, 2]]))

	assert_eq(outcome.code, ErrorCodes.SMITHING_MISSING_MATERIALS)


func test_an_unknown_recipe_is_refused() -> void:
	assert_eq(_forge(ForgeFixture.state(), "nope").code, ErrorCodes.SMITHING_UNKNOWN_RECIPE)


func test_a_missing_additive_is_refused_and_costs_nothing() -> void:
	var state := ForgeFixture.state([[INGOT, 3]])

	var outcome := _forge(state, HAT_RECIPE, BONE_DUST)

	assert_eq(outcome.code, ErrorCodes.FORGE_MISSING_ADDITIVE)
	assert_eq(ForgeFixture.count_in(state.holdings, ForgeFixture.INPUT_ID, INGOT), 3)


func test_a_full_output_is_refused() -> void:
	var rings: Array = []
	for ring_index in 16:
		rings.append(["copper_ring", 1])

	var outcome := _forge(ForgeFixture.state([[INGOT, 3]], [], rings))

	assert_eq(outcome.code, ErrorCodes.FORGE_OUTPUT_FULL)


func test_an_unknown_station_is_refused() -> void:
	var outcome := ForgeCraft.forge(
		ForgeFixture.state([[INGOT, 3]]),
		"nope",
		HAT_RECIPE,
		"",
		RandomNumberGenerator.new(),
		_content
	)

	assert_eq(outcome.code, ErrorCodes.FORGE_UNKNOWN_STATION)


func test_a_smelter_is_no_forge() -> void:
	var state := SmelterFixture.state([["raw_ore_copper", 10]])

	var outcome := ForgeCraft.forge(
		state, SmelterFixture.STATION_ID, HAT_RECIPE, "", RandomNumberGenerator.new(), _content
	)

	assert_eq(outcome.code, ErrorCodes.FORGE_UNKNOWN_STATION)
