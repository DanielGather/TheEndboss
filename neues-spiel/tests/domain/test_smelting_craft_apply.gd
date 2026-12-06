extends GutTest

# Neu geschrieben, ohne TS-Vorlage (Beschluss 20), siehe test_smelting_craft.gd. Diese Datei prüft
# `apply_smelting_craft`. Ohne die zwei Raster-Fälle der Schmiede ("continues numbering", "unique
# instance id and a non-overlapping spot"): das Ergebnis ist eine Menge im Inventar, kein Stück im
# Raster, und der Fertigungszähler bleibt.
#
# Erwartete Werte (von Hand aus den Rezepten, nicht aus dem Godot-Code):
#   smelt_ingot_copper:  frei,               10 raw_ore_copper -> 1 ingot_copper
#   smelt_ingot_iron:    ab Krypta Stufe 1,  10 raw_ore_iron   -> 1 ingot_iron
#   smelt_ingot_mithril: noch gesperrt (test_recipe_unlock.gd)
# XP und Level-ups gibt es nicht mehr (Daniel, 06.12.2026).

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
	return SmeltingCraft.apply_smelting_craft(state, outcome as SmeltingCraftPlan)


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
	assert_eq(result.events[0].message, "+3x ingot_copper")


func test_it_fires_exactly_one_crafted_event_without_xp() -> void:
	var result := _craft(SmeltingFixture.state({"raw_ore_copper": 10}))

	assert_eq(result.events.size(), 1)
	assert_eq(result.events[0].kind, GameEvent.Kind.CRAFTED)
	assert_eq(result.events[0].skill_type, Skills.SkillType.SMELTING)
	assert_eq(result.events[0].message, "+1x ingot_copper")


func test_it_keeps_the_progress_that_unlocks_recipes() -> void:
	var progress := SmeltingFixture.crypt_cleared(1)
	var records: Dictionary[String, BossRecord] = {"warlock": BossRecord.create_empty()}

	var crafted := _craft(SmeltingFixture.state({"raw_ore_copper": 10}, progress, records)).state

	assert_same(crafted.dungeon_progress, progress)
	assert_same(crafted.boss_records, records)


func test_it_takes_input_and_output_of_every_unlocked_real_recipe_from_the_config() -> void:
	# [Rezept, Zutat, Menge, Ergebnis]; Mithril ist gesperrt (test_recipe_unlock.gd).
	var expected_recipes: Array = [
		["smelt_ingot_copper", "raw_ore_copper", 10, "ingot_copper"],
		["smelt_ingot_iron", "raw_ore_iron", 10, "ingot_iron"],
	]
	for expected: Array in expected_recipes:
		var inventory: Dictionary[String, int] = {expected[1]: expected[2]}

		var result := _craft(
			SmeltingFixture.state(inventory, SmeltingFixture.crypt_cleared(1)), expected[0]
		)

		assert_eq(result.state.holdings.count_of(expected[1]), 0, "%s: Zutat" % expected[0])
		assert_eq(result.state.holdings.count_of(expected[3]), 1, "%s: Ergebnis" % expected[0])


func test_it_leaves_account_stats_and_unrelated_items_untouched() -> void:
	var stats := AccountStats.create(3, 480.0, 17, 0, 0, 0)
	var storage_entries: Array[GridItemEntry] = [GridFixture.entry("keep-1", "gear_head", 0, 0)]
	var state := CraftingState.create(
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
	assert_eq(crafted.holdings.count_of("gear_head"), 1)


func test_it_does_not_mutate_the_state_it_was_given() -> void:
	var state := SmeltingFixture.state({"raw_ore_copper": 10})

	_craft(state)

	assert_eq(SmeltingFixture.quantities(state), {"raw_ore_copper": 10})
	assert_eq(state.account_stats.equipment_crafted_count, 0)
