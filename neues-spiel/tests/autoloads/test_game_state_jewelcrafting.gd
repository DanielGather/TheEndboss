extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Juwelier 8): Der `GameState` führt das Herstellen des Rahmens aus, nach
# dem Muster von Schmelzen und Schmieden (test_game_state_crafting.gd). Erwartet aus der Config:
# craft_copper_wedge_frame = Level 1, 20 x ingot_copper -> copper_wedge_frame (ins Lager), +60 XP;
# jewelcrafting.tres: Level 2 ab 60 XP.

const RECIPE_ID: String = "craft_copper_wedge_frame"


func _find_frame(grid: Array[GridItemEntry]) -> GridItemEntry:
	for grid_entry in grid:
		if grid_entry.item_id == "copper_wedge_frame":
			return grid_entry
	return null


func test_crafting_consumes_the_ingots_and_puts_the_frame_into_the_storage() -> void:
	start_with(character_with_inventory({"ingot_copper": 25}))

	var outcome := game_state.craft_jewelcrafting_recipe(RECIPE_ID)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(
		SaveFixture.material_quantities(game_state.save_data.holdings, game_content),
		{"ingot_copper": 5}
	)
	var frame := _find_frame(game_state.save_data.storage_grid)
	assert_not_null(frame, "der Rahmen liegt im Lager")
	assert_eq(frame.instance_id, "crafted-0")
	assert_null(_find_frame(game_state.save_data.active_grid), "nicht im aktiven Raster")
	assert_eq(game_state.save_data.account_stats.equipment_crafted_count, 1)


func test_crafting_grants_60_xp_to_jewelcrafting_only() -> void:
	start_with(character_with_inventory({"ingot_copper": 20}))

	game_state.craft_jewelcrafting_recipe(RECIPE_ID)

	assert_eq(game_state.save_data.skills.jewelcrafting.xp, 60)
	assert_eq(game_state.save_data.skills.smithing.xp, 0)
	assert_eq(game_state.save_data.skills.smelting.xp, 0)


func test_crafting_announces_skill_inventory_and_grid_and_saves_once() -> void:
	start_with(character_with_inventory({"ingot_copper": 20}))

	game_state.craft_jewelcrafting_recipe(RECIPE_ID)

	assert_signal_emitted_with_parameters(
		game_state, "skill_changed", [Skills.SkillType.JEWELCRAFTING]
	)
	assert_signal_emit_count(game_state, "inventory_changed", 1)
	assert_signal_emit_count(game_state, "grid_changed", 1)
	assert_saved_once()


func test_a_level_up_adds_the_level_up_event() -> void:
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.JEWELCRAFTING, SkillProgress.create(1, 45)
	)
	start_with(character_with_inventory({"ingot_copper": 20}).with_skills(skills))

	game_state.craft_jewelcrafting_recipe(RECIPE_ID)

	assert_eq(game_state.save_data.skills.jewelcrafting.level, 2)
	assert_eq(game_state.events[1].message, "jewelcrafting ist jetzt Level 2! Neu: Achteck, Winkel")


func test_crafting_without_enough_ingots_changes_nothing() -> void:
	start_with(character_with_inventory({"ingot_copper": 19}))
	var state_before := game_state.save_data

	var outcome := game_state.craft_jewelcrafting_recipe(RECIPE_ID)

	assert_rejected_without_effect(
		outcome, ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS, state_before
	)


func test_crafting_an_unknown_recipe_is_refused() -> void:
	start_with(character_with_inventory({"ingot_copper": 20}))
	var state_before := game_state.save_data

	var outcome := game_state.craft_jewelcrafting_recipe("craft_nothing")

	assert_rejected_without_effect(outcome, ErrorCodes.JEWELCRAFTING_UNKNOWN_RECIPE, state_before)


func test_the_check_names_the_reason_without_changing_anything() -> void:
	start_with(character_with_inventory({"ingot_copper": 19}))
	var state_before := game_state.save_data

	var outcome := game_state.check_jewelcrafting_recipe(RECIPE_ID)

	assert_rejected_without_effect(
		outcome, ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS, state_before
	)


func test_the_check_approves_a_craftable_recipe() -> void:
	start_with(character_with_inventory({"ingot_copper": 20}))

	assert_true(game_state.check_jewelcrafting_recipe(RECIPE_ID).is_ok)
	assert_not_saved()


func test_crafting_before_a_game_is_loaded_is_refused() -> void:
	assert_false(game_state.craft_jewelcrafting_recipe(RECIPE_ID).is_ok)
	assert_false(game_state.check_jewelcrafting_recipe(RECIPE_ID).is_ok)


func test_a_crafted_frame_keeps_its_rolled_type_in_the_save() -> void:
	# PRD_Rahmen_Umrandung, Etappe 1: Der Typ steht an der Instanz in der Meta-Progression.
	start_with(character_with_inventory({"ingot_copper": 20}))

	game_state.craft_jewelcrafting_recipe(RECIPE_ID)

	var type_id: String = game_state.save_data.meta_progression.frame_types.get("crafted-0", "")
	assert_not_null(game_content.frame_types.get_type(type_id), type_id)
