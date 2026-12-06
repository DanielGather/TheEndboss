extends GutTest

# Neu (Daniel, 06.12.2026: „Stations-Level entfallen“): Schmelzofen und Juwelier haben kein Level
# mehr. Was ein Rezept sperrt, steht am Rezept (`unlock_requirement`, `is_locked`); entschieden
# wird an einer Stelle (`Eligibility`), aus dem Fortschritt in den Dungeons und den Boss-Rekorden.
# Erwartet aus den echten Rezepten: Kupfer ist immer frei, Eisen (10 Eisenerz je Barren) braucht
# Krypta Stufe 1 („Schaffe Krypta Stufe 1“), Mithril ist noch gar nicht verfügbar, alle 19
# Rahmen-Rezepte des Juweliers sind frei.

const IRON_ORE := "raw_ore_iron"
const IRON_INGOT := "ingot_iron"
const LOCKED_TEXT := "Schaffe Krypta Stufe 1"

var _content: GameContent


func before_all() -> void:
	_content = SmelterFixture.content()


func _plan(state: CraftingState, recipe_id: String) -> Outcome:
	return SmeltingCraft.plan_smelting_craft(state, recipe_id, _content)


func _smelt(state: CraftingState, max_ingots: int) -> Outcome:
	return SmelterCraft.smelt(state, SmelterFixture.STATION_ID, max_ingots, _content)


# Die gemeinsame Entscheidung


func test_no_requirement_is_always_met() -> void:
	assert_true(DungeonProgress.is_requirement_met(null, {}, {}))


func test_a_tier_requirement_is_met_once_the_tier_is_cleared() -> void:
	var requirement := _content.get_smelting_recipe("smelt_ingot_iron").unlock_requirement

	assert_false(DungeonProgress.is_requirement_met(requirement, {}, {}))
	assert_false(
		DungeonProgress.is_requirement_met(requirement, SmeltingFixture.crypt_cleared(0), {}),
		"betreten, aber nicht geschafft"
	)
	assert_true(
		DungeonProgress.is_requirement_met(requirement, SmeltingFixture.crypt_cleared(1), {})
	)
	assert_true(
		DungeonProgress.is_requirement_met(requirement, SmeltingFixture.crypt_cleared(4), {})
	)


func test_a_boss_requirement_is_met_once_a_tier_of_the_boss_is_cleared() -> void:
	var requirement := DungeonUnlockRequirement.new()
	requirement.kind = DungeonUnlockRequirement.Kind.BOSS_DEFEATED
	requirement.boss_id = "warlock"
	var beaten: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(1, 1, 1000, 1, "0.1.8", 1)
	}

	assert_false(DungeonProgress.is_requirement_met(requirement, {}, {}))
	assert_true(DungeonProgress.is_requirement_met(requirement, {}, beaten))


func test_a_free_recipe_has_no_lock() -> void:
	var copper := _content.get_smelting_recipe("smelt_ingot_copper")

	assert_true(Eligibility.get_recipe_lock(copper, {}, {}).is_ok)


func test_the_lock_comes_before_the_material() -> void:
	var iron := _content.get_smelting_recipe("smelt_ingot_iron")

	var blocker := Eligibility.get_recipe_blocker(iron, {}, {}, {})

	assert_eq(blocker.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(blocker.message, LOCKED_TEXT)


# Sofortiges Schmelzen


func test_copper_is_smelted_on_a_fresh_character() -> void:
	var outcome := _plan(SmeltingFixture.state({"raw_ore_copper": 10}), "smelt_ingot_copper")

	assert_true(outcome.is_ok, outcome.code)


func test_iron_is_refused_before_the_crypt_is_cleared() -> void:
	var outcome := _plan(SmeltingFixture.state({IRON_ORE: 10}), "smelt_ingot_iron")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(outcome.message, LOCKED_TEXT)


func test_iron_is_smelted_after_the_first_crypt_tier() -> void:
	var state := SmeltingFixture.state({IRON_ORE: 10}, SmeltingFixture.crypt_cleared(1))

	var outcome := _plan(state, "smelt_ingot_iron")

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	var crafted := SmeltingCraft.apply_smelting_craft(state, outcome as SmeltingCraftPlan)
	assert_eq(crafted.state.holdings.count_of(IRON_INGOT), 1)
	assert_eq(crafted.state.holdings.count_of(IRON_ORE), 0)


func test_mithril_is_always_refused() -> void:
	var beaten: Dictionary[String, BossRecord] = {}
	for encounter in _content.boss_encounters:
		beaten[encounter.boss_id] = BossRecord.create(1, 1, 1000, 1, "0.1.8", 9)
	var progress: Dictionary[String, DungeonProgressEntry] = {}
	for dungeon_def in _content.dungeon.dungeons:
		progress[dungeon_def.id] = DungeonProgressEntry.create(99, 1)
	var state := SmeltingFixture.state({"raw_ore_mithril": 10}, progress, beaten)

	var outcome := _plan(state, "smelt_ingot_mithril")

	assert_eq(outcome.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(outcome.message, "Noch nicht verfügbar.")


# Schmelzen im Ofen


func test_the_furnace_refuses_iron_before_the_crypt_is_cleared() -> void:
	var outcome := _smelt(SmelterFixture.state([[IRON_ORE, 20]]), 5)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(outcome.message, LOCKED_TEXT)


func test_the_furnace_smelts_copper_around_locked_iron() -> void:
	var outcome := _smelt(SmelterFixture.state([[IRON_ORE, 10], ["raw_ore_copper", 10]]), 5)

	assert_true(outcome.is_ok, outcome.code)
	var holdings := (outcome as SmeltResult).state.holdings
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.OUTPUT_ID, "ingot_copper"), 1)
	assert_eq(SmelterFixture.count_in(holdings, SmelterFixture.INPUT_ID, IRON_ORE), 10)


func test_the_furnace_smelts_several_iron_ingots_after_the_first_crypt_tier() -> void:
	# Zwei Barren: Der zweite sieht den Zustand nach dem ersten, die Freischaltung muss mitgehen.
	var state := SmelterFixture.state(
		[[IRON_ORE, 20]], [], [], {}, SmeltingFixture.crypt_cleared(1)
	)

	var outcome := _smelt(state, 5)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	var smelt_result := outcome as SmeltResult
	assert_eq(smelt_result.ingots_made, 2)
	assert_eq(
		SmelterFixture.count_in(smelt_result.state.holdings, SmelterFixture.OUTPUT_ID, IRON_INGOT),
		2
	)


func test_the_furnace_refuses_mithril() -> void:
	var state := SmelterFixture.state(
		[["raw_ore_mithril", 5]], [], [], {}, SmeltingFixture.crypt_cleared(9)
	)

	var outcome := _smelt(state, 5)

	assert_eq(outcome.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(outcome.message, "Noch nicht verfügbar.")


# Juwelier


func test_no_frame_recipe_is_blocked_on_a_fresh_character_with_the_material() -> void:
	assert_eq(_content.jewelcrafting_recipes.size(), 19)
	for recipe in _content.jewelcrafting_recipes:
		var materials: Dictionary[String, int] = {}
		for recipe_input in recipe.inputs:
			materials[recipe_input.item_id] = recipe_input.quantity

		var outcome := JewelcraftingCraft.plan_jewelcrafting_craft(
			SmeltingFixture.state(materials), recipe.id, _content
		)

		assert_true(outcome.is_ok, "%s: %s %s" % [recipe.id, outcome.code, outcome.message])


func test_no_frame_recipe_is_blocked_at_the_jeweler_station() -> void:
	for recipe in _content.jewelcrafting_recipes:
		var ingots: Array = []
		for recipe_input in recipe.inputs:
			ingots.append([recipe_input.item_id, recipe_input.quantity])
		var rng := RandomNumberGenerator.new()
		rng.seed = 1

		var outcome := JewelerCraft.craft(
			JewelerFixture.state(ingots), JewelerFixture.STATION_ID, recipe.id, rng, _content
		)

		assert_true(outcome.is_ok, "%s: %s %s" % [recipe.id, outcome.code, outcome.message])
