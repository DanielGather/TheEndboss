extends GameStateTestCase

# Neu, ohne TS-Vorlage: Der `GameState` hält die letzten Ereignisse (neueste zuerst, höchstens 20)
# und meldet nur die neuen mit `events_added`. In TheIdle waren es die `events` des Stores.
# Erwartete Werte (aus recipes.config.ts, von Hand): smelt_ingot_copper: 10 raw_ore_copper -> 1
# ingot_copper, +10 Schmelz-XP; craft_copper_setting_frame: 10 ingot_copper -> 1
# copper_setting_frame, +25 Juwelier-XP. smelting.tres: Level 2 ab 50 XP; jewelcrafting.tres:
# Level 2 ab 60 XP.


func _smelting_character(ore_quantity: int) -> SaveData:
	return character_with_inventory({"raw_ore_copper": ore_quantity})


func test_the_newest_events_come_first_and_only_the_last_20_are_kept() -> void:
	start_with(_smelting_character(300))

	for craft_index in 25:
		game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_eq(game_state.events.size(), GameStateScript.MAX_KEPT_EVENTS)
	assert_eq(GameStateScript.MAX_KEPT_EVENTS, 20)
	# Der letzte Eintrag in der Liste ist das älteste behaltene Ereignis, der erste das neueste.
	assert_eq(game_state.events[0].kind, GameEvent.Kind.CRAFTED)


func test_a_newer_event_stands_before_an_older_one() -> void:
	start_with(character_with_inventory({"raw_ore_copper": 10, "ingot_copper": 10}))

	game_state.craft_smelting_recipe("smelt_ingot_copper")
	game_state.craft_jewelcrafting_recipe("craft_copper_setting_frame")

	assert_eq(game_state.events[0].message, "+1x copper_setting_frame (+25 XP)")
	assert_eq(game_state.events[1].message, "+1x ingot_copper (+10 XP)")


func test_the_oldest_event_is_dropped_first_when_the_list_is_full() -> void:
	start_with(character_with_inventory({"raw_ore_copper": 300, "ingot_copper": 10}))
	game_state.craft_jewelcrafting_recipe("craft_copper_setting_frame")

	for craft_index in GameStateScript.MAX_KEPT_EVENTS:
		game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_eq(game_state.events.size(), GameStateScript.MAX_KEPT_EVENTS)
	for kept_event in game_state.events:
		assert_ne(
			kept_event.message,
			"+1x copper_setting_frame (+25 XP)",
			"das älteste ist herausgefallen"
		)


func test_events_added_carries_only_the_new_events() -> void:
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.SMELTING, SkillProgress.create(1, 40)
	)
	start_with(_smelting_character(20).with_skills(skills))
	game_state.craft_smelting_recipe("smelt_ingot_copper")
	game_state.craft_smelting_recipe("smelt_ingot_copper")

	var last_added: Array = get_signal_parameters(game_state, "events_added", 1)[0]

	assert_eq(last_added.size(), 1, "nur das zweite Herstellen (ohne Level-Up)")
	assert_eq(game_state.events.size(), 3)
