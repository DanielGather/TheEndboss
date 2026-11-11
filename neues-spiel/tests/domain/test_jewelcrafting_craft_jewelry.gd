extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 9): Schmuck herstellen, nach dem Muster von
# test_jewelcrafting_craft.gd.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _state(
	inventory: Dictionary[String, int],
	skills: SkillSet = SkillSet.create_initial(),
	storage_grid: Array[GridItemEntry] = []
) -> CraftingState:
	return CraftingState.create(
		skills,
		SaveFixture.holdings_with(inventory, _game_content, ItemHoldings.create([], storage_grid)),
		AccountStats.create_empty()
	)


## Das Lager bis zum Rand mit Ringen (eine Zelle) gefüllt, bis auf das erste Feld (dort legt sich
## der Stapel Barren ab): Es passt nichts mehr hinein, solange noch ein Barren dort liegt.
func _full_storage_grid() -> Array[GridItemEntry]:
	var storage_size := _game_content.inventory_grid_config.storage_grid_size
	var full_storage: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			if row == 0 and column == 0:
				continue  # das erste Feld bleibt frei: Dort liegt der Stapel Barren
			full_storage.append(
				GridItemEntry.create("full-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	return full_storage


# Kupferring ab Level 1, Kupferkette ab Level 3, Siegelring ab Level 8.
# Erwartung aus der Tabelle des PRDs: Ring 2 Barren / 10 XP, Kette 3 Barren / 15 XP, Siegelring
# 4 Barren / 20 XP. Das Level setzt der Test direkt, es wird im Spielstand gespeichert.


func _skills_at_level(jewelcrafting_level: int) -> SkillSet:
	return SkillSet.create_initial().with_progress(
		Skills.SkillType.JEWELCRAFTING, SkillProgress.create(jewelcrafting_level, 0)
	)


func _plan(recipe_id: String, state: CraftingState) -> Outcome:
	return JewelcraftingCraft.plan_jewelcrafting_craft(state, recipe_id, _game_content)


func test_the_copper_ring_is_craftable_at_level_1_for_2_ingots_and_10_xp() -> void:
	var state := _state({"ingot_copper": 2})
	var outcome := _plan("craft_copper_ring", state)
	assert_true(outcome.is_ok, "erwartet einen gültigen Plan, bekam %s" % outcome.code)

	var result := JewelcraftingCraft.apply_jewelcrafting_craft(
		state, outcome as JewelcraftingCraftPlan, _game_content, RandomNumberGenerator.new()
	)

	assert_eq(result.state.holdings.count_of("ingot_copper"), 0)
	assert_eq(
		GridFixture.describe(result.state.holdings.storage_grid), ["crafted-0:copper_ring@0,0/0"]
	)
	assert_eq(result.state.skills.jewelcrafting.xp, 10)
	assert_eq(result.state.account_stats.equipment_crafted_count, 1)


func test_the_copper_necklace_needs_level_3() -> void:
	var too_low := _plan("craft_copper_necklace", _state({"ingot_copper": 3}, _skills_at_level(2)))
	var enough := _plan("craft_copper_necklace", _state({"ingot_copper": 3}, _skills_at_level(3)))

	assert_eq(too_low.code, ErrorCodes.JEWELCRAFTING_LEVEL_TOO_LOW)
	assert_eq(too_low.message, "Benötigt Juwelier-Level 3")
	assert_true(enough.is_ok, "erwartet einen gültigen Plan, bekam %s" % enough.code)


func test_the_copper_necklace_costs_3_ingots_gives_15_xp_and_takes_two_cells() -> void:
	var state := _state({"ingot_copper": 3}, _skills_at_level(3))
	var outcome := _plan("craft_copper_necklace", state)

	var result := JewelcraftingCraft.apply_jewelcrafting_craft(
		state, outcome as JewelcraftingCraftPlan, _game_content, RandomNumberGenerator.new()
	)

	assert_eq(result.state.holdings.count_of("ingot_copper"), 0)
	assert_eq(result.state.skills.jewelcrafting.xp, 15)
	assert_eq(
		GridFixture.describe(result.state.holdings.storage_grid),
		["crafted-0:copper_necklace@0,0/0"]
	)
	var shapes := _game_content.get_equipment_shapes_by_item_id()
	assert_eq(shapes["copper_necklace"].rows, PackedStringArray(["X", "X"]))


func test_the_signet_ring_needs_level_8_and_4_ingots_and_gives_20_xp() -> void:
	var recipe_id := "craft_copper_signet_ring"
	var too_low := _plan(recipe_id, _state({"ingot_copper": 4}, _skills_at_level(7)))
	var missing := _plan(recipe_id, _state({"ingot_copper": 3}, _skills_at_level(8)))
	var state := _state({"ingot_copper": 4}, _skills_at_level(8))
	var enough := _plan(recipe_id, state)

	assert_eq(too_low.code, ErrorCodes.JEWELCRAFTING_LEVEL_TOO_LOW)
	assert_eq(missing.code, ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS)
	assert_true(enough.is_ok, "erwartet einen gültigen Plan, bekam %s" % enough.code)
	var result := JewelcraftingCraft.apply_jewelcrafting_craft(
		state, enough as JewelcraftingCraftPlan, _game_content, RandomNumberGenerator.new()
	)
	assert_eq(result.state.skills.jewelcrafting.xp, 20)
	assert_eq(result.state.holdings.count_of("ingot_copper"), 0)


func test_jewelry_with_a_full_storage_fails_without_using_material() -> void:
	var outcome := _plan(
		"craft_copper_ring", _state({"ingot_copper": 3}, _skills_at_level(1), _full_storage_grid())
	)

	assert_eq(outcome.code, ErrorCodes.JEWELCRAFTING_STORAGE_FULL)


# Level-up-Hinweis (PRD Juwelier v2, Abschnitt 6): Schaltet ein Level-up Rezepte frei, nennt die
# Meldung sie. Nach der Tabelle in Abschnitt 4 und 3 sind das bei Level 3: Doppelfassung, Zickzack
# und die Kupferkette.


func test_a_level_up_names_the_recipes_it_unlocks() -> void:
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.JEWELCRAFTING, SkillProgress.create(2, 100)
	)
	var state := _state({"ingot_copper": 20}, skills)
	var plan := _plan("craft_copper_wedge_frame", state)

	var result := JewelcraftingCraft.apply_jewelcrafting_craft(
		state, plan as JewelcraftingCraftPlan, _game_content, RandomNumberGenerator.new()
	)

	assert_eq(result.state.skills.jewelcrafting.level, 3)
	assert_eq(
		result.events[1].message,
		"jewelcrafting ist jetzt Level 3! Neu: Doppelfassung, Kupferkette, Zickzack"
	)


func test_a_level_up_that_unlocks_nothing_has_no_hint() -> void:
	# Level 6 (ab 600 XP) schaltet kein Rezept frei, kein Rahmen und kein Schmuck braucht es.
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.JEWELCRAFTING, SkillProgress.create(5, 540)
	)
	var state := _state({"ingot_copper": 20}, skills)
	var plan := _plan("craft_copper_wedge_frame", state)

	var result := JewelcraftingCraft.apply_jewelcrafting_craft(
		state, plan as JewelcraftingCraftPlan, _game_content, RandomNumberGenerator.new()
	)

	assert_eq(result.state.skills.jewelcrafting.level, 6)
	assert_eq(result.events[1].message, "jewelcrafting ist jetzt Level 6!")
