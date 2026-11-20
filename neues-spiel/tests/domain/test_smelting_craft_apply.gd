extends GutTest

# Neu geschrieben, ohne TS-Vorlage (Beschluss 20), siehe test_smelting_craft.gd. Diese Datei prüft
# `apply_smelting_craft`. Ohne die zwei Raster-Fälle der Schmiede ("continues numbering", "unique
# instance id and a non-overlapping spot"): das Ergebnis ist eine Menge im Inventar, kein Stück im
# Raster, und der Fertigungszähler bleibt.
#
# Erwartete Werte (von Hand aus recipes.config.ts und den Skill-Configs, nicht aus dem Godot-Code):
#   smelt_ingot_copper:  Level 1,  10 raw_ore_copper -> 1 ingot_copper,  +10 XP
#   smelt_ingot_iron:    Level 10,  1 raw_ore_iron   -> 1 ingot_iron,    +30 XP
#   smelt_ingot_mithril: Level 20,  1 raw_ore_mithril-> 1 ingot_mithril, +80 XP
#   smelting.tres: xp_per_level[0] = 50 (40 vorhandene + 10 XP heben Level 1 auf 2).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _craft(
	state: CraftingState, recipe_id: String = "smelt_ingot_copper", content: GameContent = null
) -> CraftResult:
	var used_content := _game_content if content == null else content
	var outcome := SmeltingCraft.plan_smelting_craft(state, recipe_id, used_content)
	assert_true(outcome.is_ok, "erwartet einen gültigen Plan, bekam %s" % outcome.code)
	return SmeltingCraft.apply_smelting_craft(state, outcome as SmeltingCraftPlan, used_content)


func test_it_puts_the_result_as_a_stack_into_the_storage() -> void:
	var crafted := _craft(SmeltingFixture.state({"raw_ore_copper": 10})).state

	assert_eq(crafted.holdings.count_of("ingot_copper"), 1)
	assert_eq(crafted.holdings.storage_grid.size(), 1, "der Stapel Barren, das Erz ist verbraucht")


func test_it_consumes_the_recipes_material_and_keeps_unrelated_inventory() -> void:
	var crafted := _craft(SmeltingFixture.state({"raw_ore_copper": 25, "ingot_iron": 4})).state

	assert_eq(
		SmeltingFixture.quantities(crafted),
		{"raw_ore_copper": 15, "ingot_iron": 4, "ingot_copper": 1}
	)


func test_it_adds_the_result_to_a_stack_already_held_and_removes_the_used_up_input() -> void:
	var crafted := _craft(SmeltingFixture.state({"raw_ore_copper": 10, "ingot_copper": 2})).state

	assert_eq(SmeltingFixture.quantities(crafted), {"ingot_copper": 3})


func test_it_gives_the_whole_output_quantity_of_the_recipe() -> void:
	var content := ContentFixture.build_content()
	content.smelting_recipes[0].output_quantity = 3

	var result := _craft(
		SmeltingFixture.state({"raw_ore_copper": 2}), "smelt_ingot_copper", content
	)

	assert_eq(result.state.holdings.count_of("ingot_copper"), 3)
	assert_eq(result.events[0].message, "+3x ingot_copper (+10 XP)")


func test_it_grants_the_recipes_xp_to_smelting_only_and_fires_a_crafted_event() -> void:
	var result := _craft(SmeltingFixture.state({"raw_ore_copper": 10}))

	assert_eq(result.state.skills.smelting.level, 1)
	assert_eq(result.state.skills.smelting.xp, 10)
	assert_eq(result.state.skills.smithing.level, 1)
	assert_eq(result.state.skills.smithing.xp, 0)
	assert_eq(result.events.size(), 1)
	assert_eq(result.events[0].kind, GameEvent.Kind.CRAFTED)
	assert_eq(result.events[0].skill_type, Skills.SkillType.SMELTING)
	assert_eq(result.events[0].message, "+1x ingot_copper (+10 XP)")


func test_it_fires_a_level_up_event_when_the_xp_crosses_the_next_smelting_level() -> void:
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.SMELTING, SkillProgress.create(1, 40)
	)
	var state := CraftingState.create(
		skills,
		SaveFixture.holdings_with({"raw_ore_copper": 10}, _game_content),
		AccountStats.create_empty()
	)

	var result := _craft(state)

	assert_eq(result.state.skills.smelting.level, 2)
	assert_eq(result.state.skills.smelting.xp, 50)
	assert_eq(result.events.size(), 2)
	assert_eq(result.events[1].kind, GameEvent.Kind.LEVEL_UP)
	assert_eq(result.events[1].skill_type, Skills.SkillType.SMELTING)
	assert_eq(result.events[1].message, "smelting ist jetzt Level 2!")


func test_it_takes_input_output_and_xp_of_every_real_recipe_from_the_config() -> void:
	# [Rezept, benötigtes Level, Zutat, Menge, Ergebnis, XP]
	var expected_recipes: Array = [
		["smelt_ingot_copper", 1, "raw_ore_copper", 10, "ingot_copper", 10],
		["smelt_ingot_iron", 10, "raw_ore_iron", 10, "ingot_iron", 30],
		["smelt_ingot_mithril", 20, "raw_ore_mithril", 1, "ingot_mithril", 80],
	]
	for expected: Array in expected_recipes:
		var inventory: Dictionary[String, int] = {expected[2]: expected[3]}

		var result := _craft(SmeltingFixture.state(inventory, expected[1]), expected[0])

		assert_eq(result.state.holdings.count_of(expected[2]), 0, "%s: Zutat" % expected[0])
		assert_eq(result.state.holdings.count_of(expected[4]), 1, "%s: Ergebnis" % expected[0])
		assert_eq(result.state.skills.smelting.xp, expected[5], "%s: XP" % expected[0])


func test_it_leaves_account_stats_and_unrelated_items_untouched() -> void:
	var stats := AccountStats.create(3, 480.0, 17, 0, 0, 0)
	var storage_entries: Array[GridItemEntry] = [GridFixture.entry("keep-1", "iron_hat", 0, 0)]
	var state := CraftingState.create(
		SkillSet.create_initial(),
		SaveFixture.holdings_with(
			{"raw_ore_copper": 10}, _game_content, ItemHoldings.create([], storage_entries)
		),
		stats
	)

	var crafted := _craft(state).state

	assert_eq(crafted.account_stats.equipment_crafted_count, 3)
	assert_eq(crafted.account_stats.total_damage_dealt, 480.0)
	assert_eq(crafted.account_stats.dungeon_kill_count, 17)
	assert_eq(crafted.holdings.storage_grid[0].instance_id, "keep-1")
	assert_eq(crafted.holdings.count_of("iron_hat"), 1)


func test_it_does_not_mutate_the_state_it_was_given() -> void:
	var state := SmeltingFixture.state({"raw_ore_copper": 10})

	_craft(state)

	assert_eq(SmeltingFixture.quantities(state), {"raw_ore_copper": 10})
	assert_eq(state.skills.smelting.level, 1)
	assert_eq(state.skills.smelting.xp, 0)
	assert_eq(state.account_stats.equipment_crafted_count, 0)
