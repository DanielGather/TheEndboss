extends GutTest

# Neu, ohne TS-Vorlage (PRD Einschmelzen 3.1/3.2): `ItemSalvage`. Inhalt aus der kleinen
# `ContentFixture`: iron_hat kostet 3 Kupferbarren und gibt 30 Schmiede-XP, test_ring (Juwelier)
# 5 Kupferbarren und 20 XP, boss_hat hat kein Rezept. Die Zahlen der Config stehen hier im Test.
# Erwartet bei 20 % Barren und 20 % XP: iron_hat -> 1 Barren (0,6), 6 XP; test_ring -> 1 Barren,
# 4 XP. Essenz je Stück: Normal und Gut klein, Erlesen mittel, Meisterwerk groß, Kunstwerk prächtig.

const TIER := ItemQuality.Tier


func _content() -> GameContent:
	var content := ContentFixture.build_content()
	var ring := ContentFixture.build_equipment("test_ring")
	ring.equipment_slot = GridEquipmentItemDef.EquipmentSlot.RING
	for essence_id: String in [
		"essence_small", "essence_medium", "essence_large", "essence_splendid"
	]:
		content.items.append(ContentFixture.build_stackable(essence_id))
	content.items.append_array([ring, ContentFixture.build_equipment("boss_hat")])
	var ring_recipe := JewelcraftingRecipeDef.new()
	ring_recipe.id = "craft_test_ring"
	ring_recipe.output_item_id = "test_ring"
	ring_recipe.xp_reward = 20
	ring_recipe.inputs = [RecipeInput.create("ingot_copper", 5)]
	content.jewelcrafting_recipes = [ring_recipe]
	var config := SalvageConfig.new()
	config.ingot_refund_share = 0.2
	config.xp_refund_share = 0.2
	config.essence_normal_item_id = "essence_small"
	config.essence_good_item_id = "essence_small"
	config.essence_fine_item_id = "essence_medium"
	config.essence_masterwork_item_id = "essence_large"
	config.essence_artwork_item_id = "essence_splendid"
	content.salvage_config = config
	return content


## Lager: hat-1 (0,0), hat-2 (2,0), boss-1 (4,0), ring-1 (6,0); aktives Raster: hat-a (0,0).
func _state(qualities: Dictionary[String, int] = {}) -> CraftingState:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("hat-1", "iron_hat", 0, 0, 0),
		GridItemEntry.create("hat-2", "iron_hat", 2, 0, 0),
		GridItemEntry.create("boss-1", "boss_hat", 4, 0, 0),
		GridItemEntry.create("ring-1", "test_ring", 6, 0, 0),
	]
	var active: Array[GridItemEntry] = [GridItemEntry.create("hat-a", "iron_hat", 0, 0, 0)]
	var effects: Dictionary[String, String] = {}
	for instance_id in qualities:
		if qualities[instance_id] == TIER.ARTWORK:
			effects[instance_id] = "twin_fire"
	return CraftingState.create(
		SkillSet.create_initial(),
		ItemHoldings.create(active, storage),
		AccountStats.create_empty(),
		qualities,
		effects
	)


func _ids(raw_ids: Array) -> Array[String]:
	var typed_ids: Array[String] = []
	typed_ids.assign(raw_ids)
	return typed_ids


func test_the_yield_of_a_crafted_item_rounds_the_ingots_and_the_xp() -> void:
	var salvage_yield := ItemSalvage.get_yield("iron_hat", TIER.NORMAL, _content())

	assert_eq(salvage_yield.ingots, {"ingot_copper": 1} as Dictionary[String, int])
	assert_eq(salvage_yield.essences, {"essence_small": 1} as Dictionary[String, int])
	assert_eq(salvage_yield.xp_by_skill, {Skills.SkillType.SMITHING: 6})


func test_the_jeweler_recipe_gives_xp_to_the_jeweler() -> void:
	var salvage_yield := ItemSalvage.get_yield("test_ring", TIER.NORMAL, _content())

	assert_eq(salvage_yield.ingots, {"ingot_copper": 1} as Dictionary[String, int])
	assert_eq(salvage_yield.xp_by_skill, {Skills.SkillType.JEWELCRAFTING: 4})


func test_the_size_of_the_essence_grows_with_the_quality() -> void:
	var content := _content()
	var expected: Dictionary[ItemQuality.Tier, String] = {
		TIER.NORMAL: "essence_small",
		TIER.GOOD: "essence_small",
		TIER.FINE: "essence_medium",
		TIER.MASTERWORK: "essence_large",
		TIER.ARTWORK: "essence_splendid",
	}

	for tier: ItemQuality.Tier in expected:
		assert_eq(
			ItemSalvage.get_yield("iron_hat", tier, content).essences,
			{expected[tier]: 1} as Dictionary[String, int],
			str(tier)
		)


func test_an_item_without_recipe_gives_only_the_essence() -> void:
	var salvage_yield := ItemSalvage.get_yield("boss_hat", TIER.FINE, _content())

	assert_true(salvage_yield.ingots.is_empty())
	assert_true(salvage_yield.xp_by_skill.is_empty())
	assert_eq(salvage_yield.essences, {"essence_medium": 1} as Dictionary[String, int])


func test_a_half_ingot_is_rounded_up() -> void:
	var content := _content()
	content.salvage_config.ingot_refund_share = 0.5

	assert_eq(
		ItemSalvage.get_yield("iron_hat", TIER.NORMAL, content).ingots,
		{"ingot_copper": 2} as Dictionary[String, int],
		"3 x 0,5 = 1,5 wird 2"
	)


func test_less_than_half_an_ingot_gives_none() -> void:
	var content := _content()
	content.salvage_config.ingot_refund_share = 0.1

	assert_true(ItemSalvage.get_yield("iron_hat", TIER.NORMAL, content).ingots.is_empty())


func test_the_plan_sums_up_all_items_and_puts_the_materials_into_the_storage() -> void:
	var state := _state({"hat-2": TIER.MASTERWORK})

	var plan := ItemSalvage.plan_salvage(state, _ids(["hat-1", "hat-2", "boss-1"]), _content())

	assert_true(plan.is_ok, plan.message)
	var salvage_plan := plan as SalvagePlan
	assert_eq(salvage_plan.total_yield.ingots, {"ingot_copper": 2} as Dictionary[String, int])
	assert_eq(
		salvage_plan.total_yield.essences,
		{"essence_small": 2, "essence_large": 1} as Dictionary[String, int]
	)
	assert_eq(salvage_plan.total_yield.xp_by_skill, {Skills.SkillType.SMITHING: 12})
	assert_false(salvage_plan.holdings_after.has_instance("hat-1"))
	assert_false(salvage_plan.holdings_after.has_instance("hat-2"))
	assert_false(salvage_plan.holdings_after.has_instance("boss-1"))
	assert_eq(salvage_plan.holdings_after.count_of("ingot_copper"), 2)
	assert_eq(salvage_plan.holdings_after.count_of("essence_small"), 2)
	assert_eq(salvage_plan.holdings_after.count_of("essence_large"), 1)


func test_an_item_of_the_active_grid_may_be_salvaged() -> void:
	var plan := ItemSalvage.plan_salvage(_state(), _ids(["hat-a"]), _content())

	assert_true(plan.is_ok, plan.message)
	assert_eq((plan as SalvagePlan).holdings_after.active_grid.size(), 0)


func test_a_double_id_counts_once() -> void:
	var plan := ItemSalvage.plan_salvage(_state(), _ids(["hat-1", "hat-1"]), _content())

	assert_eq(
		(plan as SalvagePlan).total_yield.essences, {"essence_small": 1} as Dictionary[String, int]
	)


func test_nothing_selected_is_refused() -> void:
	var plan := ItemSalvage.plan_salvage(_state(), _ids([]), _content())

	assert_eq(plan.code, ErrorCodes.SALVAGE_NOTHING_SELECTED)


func test_an_unknown_instance_is_refused() -> void:
	var plan := ItemSalvage.plan_salvage(_state(), _ids(["hat-1", "nope"]), _content())

	assert_false(plan.is_ok)
	assert_eq(plan.code, ErrorCodes.SALVAGE_UNKNOWN_INSTANCE)
	assert_string_contains(plan.message, "nope")


func test_material_is_not_equipment_and_is_refused() -> void:
	var holdings := SaveFixture.holdings_with({"ingot_copper": 3}, _content(), _state().holdings)
	var stack_id := ""
	for entry in holdings.storage_grid:
		if entry.item_id == "ingot_copper":
			stack_id = entry.instance_id
	var state := CraftingState.create(
		SkillSet.create_initial(), holdings, AccountStats.create_empty()
	)

	var plan := ItemSalvage.plan_salvage(state, _ids([stack_id]), _content())

	assert_eq(plan.code, ErrorCodes.SALVAGE_NOT_EQUIPMENT)


func test_without_space_for_the_return_nothing_is_salvaged() -> void:
	var content := _content()
	content.inventory_grid_config.storage_grid_size = Vector2i(2, 2)
	var storage: Array[GridItemEntry] = [GridItemEntry.create("hat-1", "iron_hat", 0, 0, 0)]
	var active: Array[GridItemEntry] = [GridItemEntry.create("hat-a", "iron_hat", 0, 0, 0)]
	var state := CraftingState.create(
		SkillSet.create_initial(), ItemHoldings.create(active, storage), AccountStats.create_empty()
	)

	var plan := ItemSalvage.plan_salvage(state, _ids(["hat-a"]), content)

	assert_eq(plan.code, ErrorCodes.SALVAGE_NO_SPACE)


func test_apply_takes_the_items_credits_the_xp_and_forgets_their_quality() -> void:
	var content := _content()
	var state := _state({"hat-1": TIER.ARTWORK, "hat-2": TIER.GOOD})
	var plan := ItemSalvage.plan_salvage(state, _ids(["hat-1", "ring-1"]), content) as SalvagePlan

	var result := ItemSalvage.apply_salvage(state, plan, content)

	assert_false(result.state.holdings.has_instance("hat-1"))
	assert_eq(result.state.skills.smithing.xp, 6)
	assert_eq(result.state.skills.jewelcrafting.xp, 4)
	assert_eq(result.state.item_qualities, {"hat-2": TIER.GOOD} as Dictionary[String, int])
	assert_true(result.state.item_artwork_effects.is_empty())


func test_enough_xp_brings_a_level_up_event() -> void:
	var content := _content()
	content.salvage_config.xp_refund_share = 1.0
	var state := _state()
	var plan := ItemSalvage.plan_salvage(state, _ids(["hat-1"]), content) as SalvagePlan

	var result := ItemSalvage.apply_salvage(state, plan, content)

	assert_gt(result.state.skills.smithing.level, 1)
	var kinds: Array[GameEvent.Kind] = []
	for event in result.events:
		kinds.append(event.kind)
	assert_has(kinds, GameEvent.Kind.LEVEL_UP)


func test_it_does_not_mutate_the_state_it_was_given() -> void:
	var content := _content()
	var state := _state({"hat-1": TIER.GOOD})
	var plan := ItemSalvage.plan_salvage(state, _ids(["hat-1"]), content) as SalvagePlan

	ItemSalvage.apply_salvage(state, plan, content)

	assert_true(state.holdings.has_instance("hat-1"))
	assert_eq(state.item_qualities, {"hat-1": TIER.GOOD} as Dictionary[String, int])
	assert_eq(state.skills.smithing.xp, 0)
