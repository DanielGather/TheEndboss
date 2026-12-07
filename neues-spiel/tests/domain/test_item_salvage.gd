extends GutTest

# Neu, ohne TS-Vorlage (PRD Einschmelzen 3.1/3.2): `ItemSalvage`. Inhalt aus der kleinen
# `ContentFixture` und zwei Rezepten des Tests: gear_head kostet 3 Kupferbarren, test_ring
# 5 Kupferbarren, boss_hat hat kein Rezept. Die Zahlen der Config stehen hier im Test.
# Erwartet bei 20 % Barren: gear_head -> 1 Barren (0,6); test_ring -> 1 Barren. Berufs-XP gibt es
# nicht mehr (Daniel, 06.12.2026). Essenz je Stück nach dem Durchschnitts-Tier seiner Werte
# (Daniel 08.12., gerundet, ein halbes Tier zählt zum schlechteren): T6 klein, T5 mittel, T4 groß,
# T3 prächtig, T2 überragend, T1 glorreich; ohne Werte (Stab, Rahmen) klein.

const TIER := ItemQuality.Tier


func _content() -> GameContent:
	var content := ContentFixture.build_content()
	var ring := ContentFixture.build_equipment("test_ring")
	ring.equipment_slot = GridEquipmentItemDef.EquipmentSlot.RING
	for essence_id: String in [
		"essence_small",
		"essence_medium",
		"essence_large",
		"essence_splendid",
		"essence_superior",
		"essence_glorious",
	]:
		content.items.append(ContentFixture.build_stackable(essence_id))
	content.items.append_array([ring, ContentFixture.build_equipment("boss_hat")])
	content.jewelcrafting_recipes = [
		ContentFixture.build_jewelcrafting_recipe("craft_hat", "gear_head", "ingot_copper", 3),
		ContentFixture.build_jewelcrafting_recipe(
			"craft_test_ring", "test_ring", "ingot_copper", 5
		),
	]
	var config := SalvageConfig.new()
	config.ingot_refund_share = 0.2
	content.salvage_config = config
	return content


## Lager: hat-1 (0,0), hat-2 (2,0), boss-1 (4,0), ring-1 (6,0); aktives Raster: hat-a (0,0).
func _state(qualities: Dictionary[String, int] = {}) -> CraftingState:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("hat-1", "gear_head", 0, 0, 0),
		GridItemEntry.create("hat-2", "gear_head", 2, 0, 0),
		GridItemEntry.create("boss-1", "boss_hat", 4, 0, 0),
		GridItemEntry.create("ring-1", "test_ring", 6, 0, 0),
	]
	var active: Array[GridItemEntry] = [GridItemEntry.create("hat-a", "gear_head", 0, 0, 0)]
	var effects: Dictionary[String, String] = {}
	for instance_id in qualities:
		if qualities[instance_id] == TIER.ARTWORK:
			effects[instance_id] = "twin_fire"
	return CraftingState.create(
		ItemHoldings.create(active, storage), AccountStats.create_empty(), qualities, effects
	)


## Werte eines Stücks mit diesem Durchschnitts-Tier: Grundwert und ein Affix in diesem Tier und
## ein Stückzahl-Affix ohne Tier (zählt nicht).
func _piece(tier: int) -> ItemAffixes:
	return SaveFixture.rolled_piece(
		&"life",
		tier,
		0.0,
		[SaveFixture.rolled(&"life_regen", tier, 0.0), SaveFixture.rolled(&"extra_pierce", 0, 0.0)]
	)


func _ids(raw_ids: Array) -> Array[String]:
	var typed_ids: Array[String] = []
	typed_ids.assign(raw_ids)
	return typed_ids


func test_the_yield_of_a_crafted_item_rounds_the_ingots() -> void:
	var salvage_yield := ItemSalvage.get_yield("gear_head", null, _content())

	assert_eq(salvage_yield.ingots, {"ingot_copper": 1} as Dictionary[String, int])
	assert_eq(salvage_yield.essences, {"essence_small": 1} as Dictionary[String, int])


func test_the_jeweler_recipe_gives_its_ingots_back_too() -> void:
	var salvage_yield := ItemSalvage.get_yield("test_ring", null, _content())

	assert_eq(salvage_yield.ingots, {"ingot_copper": 1} as Dictionary[String, int])
	assert_eq(salvage_yield.essences, {"essence_small": 1} as Dictionary[String, int])


func test_the_size_of_the_essence_follows_the_average_tier_of_the_piece() -> void:
	var content := _content()
	var expected: Dictionary[int, String] = {
		6: "essence_small",
		5: "essence_medium",
		4: "essence_large",
		3: "essence_splendid",
		2: "essence_superior",
		1: "essence_glorious",
	}

	for tier in expected:
		assert_eq(
			ItemSalvage.get_yield("gear_head", _piece(tier), content).essences,
			{expected[tier]: 1} as Dictionary[String, int],
			"T%d" % tier
		)


func test_one_good_affix_does_not_decide_alone_and_the_quality_does_not_count() -> void:
	var piece := SaveFixture.rolled_piece(
		&"life", 6, 0.0, [SaveFixture.rolled(&"crit_chance", 2, 0.5)]
	)
	var state := _state({"hat-1": TIER.ARTWORK})

	var plan := ItemSalvage.plan_salvage(
		state, _ids(["hat-1"]), _content(), null, SaveFixture.gear_store({"hat-1": piece})
	)

	assert_eq(
		(plan as SalvagePlan).total_yield.essences,
		{"essence_large": 1} as Dictionary[String, int],
		"(6 + 2) / 2 = T4, Kunstwerk zählt nicht"
	)


func test_a_piece_without_rolled_values_gives_a_small_essence() -> void:
	assert_eq(
		ItemSalvage.get_yield("boss_hat", null, _content()).essences,
		{"essence_small": 1} as Dictionary[String, int]
	)


func test_an_item_without_recipe_gives_only_the_essence() -> void:
	var salvage_yield := ItemSalvage.get_yield("boss_hat", _piece(5), _content())

	assert_true(salvage_yield.ingots.is_empty())
	assert_eq(salvage_yield.essences, {"essence_medium": 1} as Dictionary[String, int])


func test_a_half_ingot_is_rounded_up() -> void:
	var content := _content()
	content.salvage_config.ingot_refund_share = 0.5

	assert_eq(
		ItemSalvage.get_yield("gear_head", null, content).ingots,
		{"ingot_copper": 2} as Dictionary[String, int],
		"3 x 0,5 = 1,5 wird 2"
	)


func test_less_than_half_an_ingot_gives_none() -> void:
	var content := _content()
	content.salvage_config.ingot_refund_share = 0.1

	assert_true(ItemSalvage.get_yield("gear_head", null, content).ingots.is_empty())


func test_the_plan_sums_up_all_items_and_puts_the_materials_into_the_storage() -> void:
	var state := _state({"hat-2": TIER.MASTERWORK})
	var gear := SaveFixture.gear_store({"hat-1": _piece(6), "hat-2": _piece(4)})

	var plan := ItemSalvage.plan_salvage(
		state, _ids(["hat-1", "hat-2", "boss-1"]), _content(), null, gear
	)

	assert_true(plan.is_ok, plan.message)
	var salvage_plan := plan as SalvagePlan
	assert_eq(salvage_plan.total_yield.ingots, {"ingot_copper": 2} as Dictionary[String, int])
	assert_eq(
		salvage_plan.total_yield.essences,
		{"essence_small": 2, "essence_large": 1} as Dictionary[String, int]
	)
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
	var state := CraftingState.create(holdings, AccountStats.create_empty())

	var plan := ItemSalvage.plan_salvage(state, _ids([stack_id]), _content())

	assert_eq(plan.code, ErrorCodes.SALVAGE_NOT_EQUIPMENT)


func test_without_space_for_the_return_nothing_is_salvaged() -> void:
	var content := _content()
	content.inventory_grid_config.storage_grid_size = Vector2i(2, 2)
	var storage: Array[GridItemEntry] = [GridItemEntry.create("hat-1", "gear_head", 0, 0, 0)]
	var active: Array[GridItemEntry] = [GridItemEntry.create("hat-a", "gear_head", 0, 0, 0)]
	var state := CraftingState.create(
		ItemHoldings.create(active, storage), AccountStats.create_empty()
	)

	var plan := ItemSalvage.plan_salvage(state, _ids(["hat-a"]), content)

	assert_eq(plan.code, ErrorCodes.SALVAGE_NO_SPACE)


func test_apply_takes_the_items_and_forgets_their_quality_without_any_event() -> void:
	var content := _content()
	var state := _state({"hat-1": TIER.ARTWORK, "hat-2": TIER.GOOD})
	var plan := ItemSalvage.plan_salvage(state, _ids(["hat-1", "ring-1"]), content) as SalvagePlan

	var result := ItemSalvage.apply_salvage(state, plan)

	assert_false(result.state.holdings.has_instance("hat-1"))
	assert_false(result.state.holdings.has_instance("ring-1"))
	assert_eq(result.events.size(), 0)
	assert_eq(result.state.item_qualities, {"hat-2": TIER.GOOD} as Dictionary[String, int])
	assert_true(result.state.item_artwork_effects.is_empty())


func test_it_does_not_mutate_the_state_it_was_given() -> void:
	var content := _content()
	var state := _state({"hat-1": TIER.GOOD})
	var plan := ItemSalvage.plan_salvage(state, _ids(["hat-1"]), content) as SalvagePlan

	ItemSalvage.apply_salvage(state, plan)

	assert_true(state.holdings.has_instance("hat-1"))
	assert_eq(state.item_qualities, {"hat-1": TIER.GOOD} as Dictionary[String, int])
