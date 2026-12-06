extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 3 und 6, Etappe 3): Rahmen bekommen beim Herstellen
# (`apply_jewelcrafting_craft`) nie eine Qualität, auch keine erzwungene (`forced_roll`), und lassen
# die Qualitätsdaten des Zustands, wie sie sind. Seit dem Abbau des Schmucks (06.12.2026) stellt der
# Juwelier nur noch Rahmen her; gewürfelt wird beim Herstellen nichts mehr.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const TIER := ItemQuality.Tier

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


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


# Ein Rahmen bekommt keine Qualität


func test_existing_quality_data_stays() -> void:
	var state := _state(
		{"ingot_copper": 10},
		SkillSet.create_initial(),
		{"crafted-9": TIER.MASTERWORK},
		{"crafted-8": "twin_fire"}
	)

	var result := _craft("craft_copper_setting_frame", state, _rng(1), _forced(TIER.GOOD))

	assert_eq(result.state.item_qualities, {"crafted-9": TIER.MASTERWORK})
	assert_eq(result.state.item_artwork_effects, {"crafted-8": "twin_fire"})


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


# Schmelzen reicht die Qualitätsdaten durch


func test_smelting_keeps_the_quality_data_of_the_state() -> void:
	var state := _state({"raw_ore_copper": 10}, SkillSet.create_initial(), {"crafted-9": TIER.FINE})
	var plan := SmeltingCraft.plan_smelting_craft(state, "smelt_ingot_copper", _game_content)
	assert_true(plan.is_ok, plan.code)

	var result := SmeltingCraft.apply_smelting_craft(
		state, plan as SmeltingCraftPlan, _game_content
	)

	assert_eq(result.state.item_qualities, {"crafted-9": TIER.FINE})
