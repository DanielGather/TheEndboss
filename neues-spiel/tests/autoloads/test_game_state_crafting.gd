extends GameStateTestCase

# Neu, ohne TS-Vorlage: In TheIdle sind `craftSmithingRecipe` und der Tick (`processing.ts`)
# Aktionen des Stores: plan, apply, `set(...)`, `persist`. Hier führt der `GameState` das für beide
# Handwerke aus: `plan_*` entscheidet, `apply_*` wendet an, der Zustand wird ersetzt, die Signale
# kommen, der `SaveService` speichert. Ein Fehlschlag ist ein `Outcome` mit Code und ändert nichts.
#
# Erwartete Werte (aus recipes.config.ts und den Skill-Configs, von Hand):
#   smelt_ingot_copper: Level 1, 10 raw_ore_copper -> 1 ingot_copper, +10 Schmelz-XP
#   craft_iron_hat:     Level 1, 3 ingot_copper -> 1 iron_hat (ins Lager), +30 Schmiede-XP
#   smelting.tres: Level 2 ab 50 XP. smithing.tres: Level 2 ab 60 XP.
# Der Ausgangszustand ist ein neuer Charakter (Starter-Items im Lager) mit einem Inventar.


func _smelting_character(ore_quantity: int) -> SaveData:
	return character_with_inventory({"raw_ore_copper": ore_quantity})


# Schmelzen


func test_smelting_consumes_the_ore_and_books_the_ingot() -> void:
	start_with(_smelting_character(25))

	var outcome := game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(game_state.save_data.inventory, {"raw_ore_copper": 15, "ingot_copper": 1})


func test_smelting_grants_the_xp_to_smelting_only() -> void:
	start_with(_smelting_character(10))

	game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_eq(game_state.save_data.skills.smelting.xp, 10)
	assert_eq(game_state.save_data.skills.smelting.level, 1)
	assert_eq(game_state.save_data.skills.smithing.xp, 0)


func test_smelting_announces_the_skill_and_the_inventory_but_not_the_grids_or_the_stats() -> void:
	start_with(_smelting_character(10))

	game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_signal_emit_count(game_state, "inventory_changed", 1)
	assert_signal_emit_count(game_state, "skill_changed", 1)
	assert_signal_emitted_with_parameters(game_state, "skill_changed", [Skills.SkillType.SMELTING])
	assert_signal_not_emitted(game_state, "grid_changed")
	assert_signal_not_emitted(game_state, "stats_changed")
	assert_signal_not_emitted(game_state, "account_stats_changed")


func test_smelting_adds_a_crafted_event() -> void:
	start_with(_smelting_character(10))

	game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_eq(game_state.events.size(), 1)
	assert_eq(game_state.events[0].kind, GameEvent.Kind.CRAFTED)
	assert_eq(game_state.events[0].message, "+1x ingot_copper (+10 XP)")
	assert_signal_emit_count(game_state, "events_added", 1)


func test_a_level_up_adds_the_level_up_event_after_the_crafted_event() -> void:
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.SMELTING, SkillProgress.create(1, 40)
	)
	start_with(_smelting_character(10).with_skills(skills))

	game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_eq(game_state.save_data.skills.smelting.level, 2)
	assert_eq(game_state.events.size(), 2)
	assert_eq(game_state.events[0].kind, GameEvent.Kind.CRAFTED)
	assert_eq(game_state.events[1].kind, GameEvent.Kind.LEVEL_UP)
	assert_eq(game_state.events[1].message, "smelting ist jetzt Level 2!")


func test_smelting_saves_once_and_the_saved_state_is_the_state_of_the_game() -> void:
	start_with(_smelting_character(10))

	game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_saved_once()


func test_smelting_without_enough_material_changes_nothing_and_saves_nothing() -> void:
	start_with(_smelting_character(9))
	var state_before := game_state.save_data

	var outcome := game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_rejected_without_effect(outcome, ErrorCodes.RECIPE_MISSING_MATERIALS, state_before)
	assert_eq(game_state.events.size(), 0)


func test_smelting_an_unknown_recipe_is_refused() -> void:
	start_with(_smelting_character(10))
	var state_before := game_state.save_data

	var outcome := game_state.craft_smelting_recipe("smelt_does_not_exist")

	assert_rejected_without_effect(outcome, ErrorCodes.SMELTING_UNKNOWN_RECIPE, state_before)


func test_smelting_above_the_level_is_refused() -> void:
	start_with(character_with_inventory({"raw_ore_iron": 1}))
	var state_before := game_state.save_data

	var outcome := game_state.craft_smelting_recipe("smelt_ingot_iron")

	assert_rejected_without_effect(outcome, ErrorCodes.RECIPE_LEVEL_TOO_LOW, state_before)


func test_smelting_replaces_the_state_instead_of_changing_it() -> void:
	start_with(_smelting_character(10))
	var state_before := game_state.save_data

	game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_ne(game_state.save_data, state_before)
	assert_eq(state_before.inventory, {"raw_ore_copper": 10})
	assert_eq(state_before.skills.smelting.xp, 0)


# Schmieden


func test_smithing_puts_the_piece_into_the_storage_and_consumes_the_ingots() -> void:
	start_with(character_with_inventory({"ingot_copper": 3}))

	var outcome := game_state.craft_smithing_recipe("craft_iron_hat")

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(game_state.save_data.inventory, {"ingot_copper": 0})
	assert_eq(game_state.save_data.storage_grid.size(), 4, "3 Starter-Items und das neue Stück")
	assert_eq(game_state.save_data.storage_grid[3].instance_id, "crafted-0")
	assert_eq(game_state.save_data.storage_grid[3].item_id, "iron_hat")
	assert_eq(game_state.save_data.account_stats.equipment_crafted_count, 1)


func test_smithing_grants_the_xp_to_smithing_only_and_adds_the_event() -> void:
	start_with(character_with_inventory({"ingot_copper": 3}))

	game_state.craft_smithing_recipe("craft_iron_hat")

	assert_eq(game_state.save_data.skills.smithing.xp, 30)
	assert_eq(game_state.save_data.skills.smelting.xp, 0)
	assert_eq(game_state.events[0].message, "+1x iron_hat (+30 XP)")


func test_smithing_announces_inventory_storage_skill_and_counter_but_not_the_stats() -> void:
	# Das neue Stück liegt im Lager: Die Endwerte ändern sich erst, wenn es ins aktive Raster kommt.
	start_with(character_with_inventory({"ingot_copper": 3}))

	game_state.craft_smithing_recipe("craft_iron_hat")

	assert_signal_emit_count(game_state, "inventory_changed", 1)
	assert_signal_emit_count(game_state, "grid_changed", 1)
	assert_signal_emitted_with_parameters(game_state, "skill_changed", [Skills.SkillType.SMITHING])
	assert_signal_emit_count(game_state, "account_stats_changed", 1)
	assert_signal_not_emitted(game_state, "stats_changed")
	assert_signal_not_emitted(game_state, "item_upgrades_changed")


func test_smithing_saves_once() -> void:
	start_with(character_with_inventory({"ingot_copper": 3}))

	game_state.craft_smithing_recipe("craft_iron_hat")

	assert_saved_once()


func test_every_crafted_piece_gets_its_own_instance_id() -> void:
	start_with(character_with_inventory({"ingot_copper": 6}))

	game_state.craft_smithing_recipe("craft_iron_hat")
	game_state.craft_smithing_recipe("craft_iron_hat")

	var instance_ids: Array[String] = []
	for grid_entry in game_state.save_data.storage_grid:
		instance_ids.append(grid_entry.instance_id)
	assert_has(instance_ids, "crafted-0")
	assert_has(instance_ids, "crafted-1")


func test_smithing_without_enough_material_changes_nothing_and_saves_nothing() -> void:
	start_with(character_with_inventory({"ingot_copper": 2}))
	var state_before := game_state.save_data

	var outcome := game_state.craft_smithing_recipe("craft_iron_hat")

	assert_rejected_without_effect(outcome, ErrorCodes.SMITHING_MISSING_MATERIALS, state_before)


func test_smithing_with_a_full_storage_loses_no_material() -> void:
	# Das Lager ist mit Ringen (1 Zelle) gefüllt.
	var storage_size := game_content.inventory_grid_config.storage_grid_size
	var full_storage: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			full_storage.append(
				GridItemEntry.create("filler-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	start_with(character_with_inventory({"ingot_copper": 3}).with_storage_grid(full_storage))
	var state_before := game_state.save_data

	var outcome := game_state.craft_smithing_recipe("craft_iron_hat")

	assert_rejected_without_effect(outcome, ErrorCodes.SMITHING_STORAGE_FULL, state_before)
	assert_eq(game_state.save_data.inventory, {"ingot_copper": 3})


func test_smithing_an_unknown_recipe_is_refused() -> void:
	start_with(character_with_inventory({"ingot_copper": 3}))
	var state_before := game_state.save_data

	var outcome := game_state.craft_smithing_recipe("craft_does_not_exist")

	assert_rejected_without_effect(outcome, ErrorCodes.SMITHING_UNKNOWN_RECIPE, state_before)
