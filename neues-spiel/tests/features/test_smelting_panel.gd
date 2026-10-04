extends SmeltingPanelTestCase

# Portiert aus SmeltingPanel.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): das
# Schmelz-Fenster mit dem Skill-Stand (Name, Level, XP-Balken, "XP / XP"), links die Liste der
# Barren, rechts (nach dem Anklicken) das Detail. Neu gegenüber der Referenz (Beschluss 20): Das
# Herstellen ist sofort, es gibt keinen Fortschrittsbalken, keine Dauer und keinen Stop. Das Panel
# liest nur den `GameState` und ruft seine Aktion `craft_smelting_recipe` (Beschluss 35: `refresh()`
# einmal in `_ready()` und danach bei jedem Signal; vor dem Laden "noch nicht geladen").
#
# Erwartete Zahlen aus `recipes.config.ts` und der Schmelz-Kurve gerechnet: Kupferbarren = 10
# Kupfererz, Level 1, 10 XP; Level 2 beginnt bei 50 XP, Level 3 bei 181 XP.

# Vor dem Laden


func test_before_the_game_is_loaded_the_panel_says_so_and_hides_the_content() -> void:
	var panel := build_panel()

	assert_true((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_false((panel.get_node("%LoadedContent") as Control).visible)


func test_after_loading_the_content_is_shown() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({}))

	assert_false((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_true((panel.get_node("%LoadedContent") as Control).visible)


func test_a_panel_built_after_the_game_started_shows_the_state_at_once() -> void:
	start_game_with(new_character_with_smelting(2, 120, {}))

	var panel := build_panel()

	assert_true((panel.get_node("%LoadedContent") as Control).visible)
	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 2")


func test_after_a_load_failure_the_panel_keeps_saying_not_loaded() -> void:
	var panel := build_panel()
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")
	GameState.start()
	assert_push_error("SAVE_FILE_CORRUPT")

	assert_true((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_false((panel.get_node("%LoadedContent") as Control).visible)


# Skill-Stand und Liste


func test_the_skill_badge_shows_the_smelting_state() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_smelting(2, 120, {}))

	assert_eq(badge_text(panel, "NameLabel"), "Schmelze")
	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 2")
	assert_eq(badge_text(panel, "XpDetailLabel"), "70 / 131 XP")


func test_a_new_character_starts_at_level_one_without_xp() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({}))

	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 1")
	assert_eq(badge_text(panel, "XpDetailLabel"), "0 / 50 XP")


func test_the_list_shows_the_three_smelting_recipes_with_the_owned_bars() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({"ingot_copper": 4}))

	var list := list_of(panel)
	assert_eq(list.get_child_count(), 3)
	assert_eq((list.get_child(0).get_node("%NameLabel") as Label).text, "Kupferbarren")
	assert_eq((list.get_child(0).get_node("%OwnedLabel") as Label).text, "×4")
	assert_eq((list.get_child(1).get_node("%NameLabel") as Label).text, "Eisenbarren")
	assert_eq((list.get_child(1).get_node("%OwnedLabel") as Label).text, "×0")


func test_recipes_above_the_level_are_locked_in_the_list() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_smelting(10, 2000, {}))

	assert_eq(list_of(panel).get_child(1).modulate.a, 1.0, "Level 10 ist erreicht")
	assert_lt(list_of(panel).get_child(2).modulate.a, 1.0, "Level 20 fehlt noch")


# Auswahl und Detail


func test_without_a_choice_the_hint_is_shown_instead_of_the_detail() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({}))

	assert_false(detail_of(panel).visible)
	var hint := panel.get_node("%RecipeLayout").get_node("%HintLabel") as Label
	assert_eq(hint.text, "Wähle links einen Barren aus, um Material und Belohnung zu sehen.")


func test_choosing_a_recipe_shows_its_detail() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 4}))

	choose(panel, "smelt_ingot_copper")

	assert_true(detail_of(panel).visible)
	assert_eq(detail_header_text(panel, "NameLabel"), "Kupferbarren")
	assert_eq((detail_of(panel).get_node("%RewardLabel") as Label).text, "Belohnung: +10 XP")


func test_the_chosen_recipe_is_marked_in_the_list() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({}))

	choose(panel, "smelt_ingot_iron")

	assert_true((list_of(panel).get_child(1).get_node("%Frame") as Button).button_pressed)
	assert_false((list_of(panel).get_child(0).get_node("%Frame") as Button).button_pressed)


func test_the_choice_survives_a_refresh() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({}))
	choose(panel, "smelt_ingot_iron")

	GameState.collect_dungeon_loot({"raw_ore_iron": 3})

	assert_true(detail_of(panel).visible)
	assert_eq(detail_header_text(panel, "NameLabel"), "Eisenbarren")
	assert_true((list_of(panel).get_child(1).get_node("%Frame") as Button).button_pressed)


func test_without_the_material_the_button_is_disabled_with_the_reason() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 9}))

	choose(panel, "smelt_ingot_copper")

	assert_true(craft_button_of(panel).disabled)
	assert_eq((detail_of(panel).get_node("%BlockedLabel") as Label).text, "Nicht genug Material")


func test_with_a_missing_level_the_reason_names_the_level() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_iron": 9}))

	choose(panel, "smelt_ingot_iron")

	assert_true(craft_button_of(panel).disabled)
	assert_eq(
		(detail_of(panel).get_node("%BlockedLabel") as Label).text, "Benötigt Schmelz-Level 10"
	)


func test_the_detail_follows_the_inventory() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 9}))
	choose(panel, "smelt_ingot_copper")
	assert_true(craft_button_of(panel).disabled)

	GameState.collect_dungeon_loot({"raw_ore_copper": 1})

	assert_false(craft_button_of(panel).disabled, "10 Erz reichen jetzt")
