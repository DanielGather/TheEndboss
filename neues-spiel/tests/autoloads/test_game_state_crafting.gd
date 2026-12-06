extends GameStateTestCase

# Neu, ohne TS-Vorlage: In TheIdle ist der Tick (`processing.ts`) eine Aktion des Stores: plan,
# apply, `set(...)`, `persist`. Hier führt der `GameState` das für das Schmelzen aus: `plan_*`
# entscheidet, `apply_*` wendet an, der Zustand wird ersetzt, die Signale kommen, der `SaveService`
# speichert. Ein Fehlschlag ist ein `Outcome` mit Code und ändert nichts. (Das Schmieden von
# Ausrüstung ist seit dem 06.12.2026 abgebaut; den Juwelier prüft test_game_state_jewelcrafting.gd.)
#
# Erwartete Werte (aus recipes.config.ts und den Skill-Configs, von Hand):
#   smelt_ingot_copper: Level 1, 10 raw_ore_copper -> 1 ingot_copper, +10 Schmelz-XP
#   smelting.tres: Level 2 ab 50 XP.
# Der Ausgangszustand ist ein neuer Charakter (Starter-Items im Lager) mit einem Inventar.


func _smelting_character(ore_quantity: int) -> SaveData:
	return character_with_inventory({"raw_ore_copper": ore_quantity})


# Schmelzen


func test_smelting_consumes_the_ore_and_books_the_ingot() -> void:
	start_with(_smelting_character(25))

	var outcome := game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(
		SaveFixture.material_quantities(game_state.save_data.holdings, game_content),
		{"raw_ore_copper": 15, "ingot_copper": 1}
	)


func test_smelting_grants_the_xp_to_smelting_only() -> void:
	start_with(_smelting_character(10))

	game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_eq(game_state.save_data.skills.smelting.xp, 10)
	assert_eq(game_state.save_data.skills.smelting.level, 1)
	assert_eq(game_state.save_data.skills.smithing.xp, 0)


func test_smelting_announces_the_skill_the_inventory_and_the_stacks_but_not_the_stats() -> void:
	start_with(_smelting_character(10))

	game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_signal_emit_count(game_state, "inventory_changed", 1)
	assert_signal_emit_count(game_state, "skill_changed", 1)
	assert_signal_emitted_with_parameters(game_state, "skill_changed", [Skills.SkillType.SMELTING])
	assert_signal_emit_count(game_state, "grid_changed", 1)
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
	assert_eq(
		SaveFixture.material_quantities(state_before.holdings, game_content), {"raw_ore_copper": 10}
	)
	assert_eq(state_before.skills.smelting.xp, 0)
