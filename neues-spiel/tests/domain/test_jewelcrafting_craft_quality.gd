extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 3 und 6, Etappe 3): Die Qualität wird beim Herstellen
# gewürfelt (`apply_jewelcrafting_craft`) und an der Instanz gespeichert. Rahmen bekommen nie eine
# Qualität. Der Zufallsgenerator kommt als Parameter (Regel 5); `forced_roll` ersetzt den Wurf
# (Dev-Werkzeug). Normal wird nicht gespeichert (eine fehlende Instanz ist Normal).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const TIER := ItemQuality.Tier

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _skills_at_level(jewelcrafting_level: int) -> SkillSet:
	return SkillSet.create_initial().with_progress(
		Skills.SkillType.JEWELCRAFTING, SkillProgress.create(jewelcrafting_level, 0)
	)


func _state(
	inventory: Dictionary[String, int],
	skills: SkillSet = SkillSet.create_initial(),
	qualities: Dictionary[String, int] = {},
	effects: Dictionary[String, String] = {},
	pity: Dictionary[Skills.SkillType, int] = {}
) -> CraftingState:
	return CraftingState.create(
		skills,
		SaveFixture.holdings_with(inventory, _game_content),
		AccountStats.create_empty(),
		qualities,
		effects,
		pity
	)


func _craft(
	recipe_id: String,
	state: CraftingState,
	rng: RandomNumberGenerator,
	forced_roll: QualityRollResult = null
) -> CraftResult:
	var plan := JewelcraftingCraft.plan_jewelcrafting_craft(state, recipe_id, _game_content)
	assert_true(plan.is_ok, "erwartet einen gültigen Plan, bekam %s" % plan.code)
	return JewelcraftingCraft.apply_jewelcrafting_craft(
		state, plan as JewelcraftingCraftPlan, _game_content, rng, forced_roll
	)


func _forced(tier: ItemQuality.Tier, effect_id: String = "", pity: int = 0) -> QualityRollResult:
	return QualityRoll.build_forced(_game_content.quality_config, tier, effect_id, pity)


func _pity_of(state: CraftingState) -> int:
	return state.quality_pity.get(Skills.SkillType.JEWELCRAFTING, 0)


# Speichern an der Instanz


func test_a_forced_good_ring_is_stored_on_the_new_instance() -> void:
	var result := _craft(
		"craft_copper_ring", _state({"ingot_copper": 2}), _rng(1), _forced(TIER.GOOD)
	)

	assert_eq(result.state.item_qualities, {"crafted-0": TIER.GOOD})
	assert_eq(result.state.item_artwork_effects, {})


func test_a_forced_artwork_stores_quality_and_effect() -> void:
	var forced := _forced(TIER.ARTWORK, "ember_core")

	var result := _craft("craft_copper_ring", _state({"ingot_copper": 2}), _rng(1), forced)

	assert_eq(result.state.item_qualities, {"crafted-0": TIER.ARTWORK})
	assert_eq(result.state.item_artwork_effects, {"crafted-0": "ember_core"})


func test_a_normal_result_is_not_stored() -> void:
	var result := _craft(
		"craft_copper_ring", _state({"ingot_copper": 2}), _rng(1), _forced(TIER.NORMAL)
	)

	assert_eq(result.state.item_qualities, {})


func test_the_quality_belongs_to_the_instance_that_was_just_crafted() -> void:
	var stats := AccountStats.create(5, 0.0, 0, 0, 0, 0)
	var state := CraftingState.create(
		SkillSet.create_initial(),
		SaveFixture.holdings_with({"ingot_copper": 2}, _game_content),
		stats
	)

	var result := _craft("craft_copper_ring", state, _rng(1), _forced(TIER.FINE))

	assert_eq(result.state.holdings.storage_grid[0].instance_id, "crafted-5")
	assert_eq(result.state.item_qualities, {"crafted-5": TIER.FINE})


func test_existing_quality_data_stays() -> void:
	var state := _state(
		{"ingot_copper": 2},
		SkillSet.create_initial(),
		{"crafted-9": TIER.MASTERWORK},
		{"crafted-8": "twin_fire"}
	)

	var result := _craft("craft_copper_ring", state, _rng(1), _forced(TIER.GOOD))

	assert_eq(result.state.item_qualities["crafted-9"], TIER.MASTERWORK)
	assert_eq(result.state.item_artwork_effects, {"crafted-8": "twin_fire"})
	assert_eq(result.state.item_qualities["crafted-0"], TIER.GOOD)


func test_the_given_state_is_not_changed() -> void:
	var state := _state({"ingot_copper": 2})

	_craft("craft_copper_ring", state, _rng(1), _forced(TIER.ARTWORK, "twin_fire"))

	assert_eq(state.item_qualities, {})
	assert_eq(state.item_artwork_effects, {})
	assert_eq(state.quality_pity, {})


# Mitleids-Zähler


func test_a_craft_without_a_masterwork_counts_the_pity_up() -> void:
	var state := _state(
		{"ingot_copper": 2}, SkillSet.create_initial(), {}, {}, {Skills.SkillType.JEWELCRAFTING: 4}
	)

	var result := _craft("craft_copper_ring", state, _rng(1), _forced(TIER.GOOD, "", 4))

	assert_eq(_pity_of(result.state), 5)


func test_a_masterwork_resets_the_pity() -> void:
	var state := _state(
		{"ingot_copper": 2}, SkillSet.create_initial(), {}, {}, {Skills.SkillType.JEWELCRAFTING: 4}
	)

	var result := _craft("craft_copper_ring", state, _rng(1), _forced(TIER.MASTERWORK, "", 4))

	assert_eq(_pity_of(result.state), 0)


func test_the_30th_ring_without_a_masterwork_is_at_least_a_masterwork_for_any_seed() -> void:
	for seed_value in 100:
		var state := _state(
			{"ingot_copper": 2},
			SkillSet.create_initial(),
			{},
			{},
			{Skills.SkillType.JEWELCRAFTING: 29}
		)

		var result := _craft("craft_copper_ring", state, _rng(seed_value))

		assert_gte(result.state.item_qualities.get("crafted-0", TIER.NORMAL), TIER.MASTERWORK)
		assert_eq(_pity_of(result.state), 0)


# Gewürfelt wird nur bei Schmuck


func test_a_frame_never_gets_a_quality_even_when_one_is_forced() -> void:
	var result := _craft(
		"craft_copper_setting_frame",
		_state({"ingot_copper": 10}),
		_rng(1),
		_forced(TIER.ARTWORK, "twin_fire")
	)

	assert_eq(result.state.item_qualities, {})
	assert_eq(result.state.item_artwork_effects, {})


func test_a_frame_does_not_touch_the_pity_counter() -> void:
	var state := _state(
		{"ingot_copper": 20},
		SkillSet.create_initial(),
		{},
		{},
		{Skills.SkillType.JEWELCRAFTING: 12}
	)

	var result := _craft("craft_copper_wedge_frame", state, _rng(1))

	assert_eq(_pity_of(result.state), 12)


# Gewürfelt wird mit dem Level-Abstand des Berufs


func test_the_roll_uses_the_level_of_the_skill_and_the_level_of_the_recipe() -> void:
	# Kupferkette (Rezept-Level 3) bei Juwelier-Level 8: Abstand 5.
	for seed_value in 50:
		var state := _state({"ingot_copper": 3}, _skills_at_level(8))
		var expected := QualityRoll.roll(
			_game_content.quality_config,
			_game_content.artwork_effect_pool,
			8,
			3,
			0,
			_rng(seed_value)
		)

		var result := _craft("craft_copper_necklace", state, _rng(seed_value))

		var stored_tier: int = result.state.item_qualities.get("crafted-0", TIER.NORMAL)
		assert_eq(stored_tier, expected.tier, "Seed %d" % seed_value)
		assert_eq(result.state.item_artwork_effects.get("crafted-0", ""), expected.effect_id)


func test_every_rolled_artwork_has_an_effect_of_the_pool() -> void:
	var artwork_count := 0
	for seed_value in 3000:
		var result := _craft("craft_copper_ring", _state({"ingot_copper": 2}), _rng(seed_value))
		if result.state.item_qualities.get("crafted-0", TIER.NORMAL) == TIER.ARTWORK:
			artwork_count += 1
			var effect_id: String = result.state.item_artwork_effects["crafted-0"]
			assert_not_null(_game_content.artwork_effect_pool.get_effect(effect_id), effect_id)

	assert_gt(artwork_count, 0, "bei 3000 Würfen à 0,1 % kommt mindestens ein Kunstwerk")


# Schmelzen und Schmieden reichen die Qualitätsdaten durch


func test_smithing_keeps_the_quality_data_of_the_state() -> void:
	var state := _state(
		{"ingot_copper": 3},
		SkillSet.create_initial(),
		{"crafted-9": TIER.GOOD},
		{"crafted-9": "twin_fire"},
		{Skills.SkillType.JEWELCRAFTING: 3}
	)
	var plan := SmithingCraft.plan_smithing_craft(state, "craft_iron_hat", _game_content)
	assert_true(plan.is_ok, plan.code)

	var result := SmithingCraft.apply_smithing_craft(
		state, plan as SmithingCraftPlan, _game_content
	)

	assert_eq(result.state.item_qualities, {"crafted-9": TIER.GOOD})
	assert_eq(result.state.item_artwork_effects, {"crafted-9": "twin_fire"})
	assert_eq(result.state.quality_pity, {Skills.SkillType.JEWELCRAFTING: 3})


func test_smelting_keeps_the_quality_data_of_the_state() -> void:
	var state := _state({"raw_ore_copper": 10}, SkillSet.create_initial(), {"crafted-9": TIER.FINE})
	var plan := SmeltingCraft.plan_smelting_craft(state, "smelt_ingot_copper", _game_content)
	assert_true(plan.is_ok, plan.code)

	var result := SmeltingCraft.apply_smelting_craft(
		state, plan as SmeltingCraftPlan, _game_content
	)

	assert_eq(result.state.item_qualities, {"crafted-9": TIER.FINE})
