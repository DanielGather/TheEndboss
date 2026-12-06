extends SmeltingPanelTestCase

# Portiert aus SmeltingPanel.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): das
# Schmelz-Fenster, links die Liste der
# Barren, rechts (nach dem Anklicken) das Detail. Neu gegenüber der Referenz (Beschluss 20): Das
# Herstellen ist sofort, es gibt keinen Fortschrittsbalken, keine Dauer und keinen Stop. Das Panel
# liest nur den `GameState` und ruft seine Aktion `craft_smelting_recipe` (Beschluss 35: `refresh()`
# einmal in `_ready()` und danach bei jedem Signal; vor dem Laden "noch nicht geladen").
#
# Erwartet aus den Rezepten: Kupferbarren = 10 Kupfererz, frei; Eisenbarren ab Krypta Stufe 1;
# Mithril noch gesperrt. Einen Skill-Stand (Level, XP) zeigt das Fenster nicht mehr (Daniel,
# 06.12.2026).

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
	start_game_with(new_character_with_inventory({"ingot_copper": 4}))

	var panel := build_panel()

	assert_true((panel.get_node("%LoadedContent") as Control).visible)
	assert_eq((list_of(panel).get_child(0).get_node("%OwnedLabel") as Label).text, "×4")


func test_after_a_load_failure_the_panel_keeps_saying_not_loaded() -> void:
	var panel := build_panel()
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")
	GameState.start()
	assert_push_error("SAVE_FILE_CORRUPT")

	assert_true((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_false((panel.get_node("%LoadedContent") as Control).visible)


# Liste


func test_the_panel_shows_no_skill_level_and_no_xp_bar() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({}))

	assert_null(panel.get_node_or_null("%SkillBadge"))
	assert_eq(panel.find_children("*", "ProgressBar", true, false).size(), 0)
	# Der erste Baustein des Inhalts ist jetzt die Rezept-Ansicht: keine leere Zeile darüber.
	var loaded_content := panel.get_node("%LoadedContent")
	assert_eq(loaded_content.get_child(0), panel.get_node("%RecipeLayout"))


func test_the_list_shows_the_three_smelting_recipes_with_the_owned_bars() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({"ingot_copper": 4}))

	var list := list_of(panel)
	assert_eq(list.get_child_count(), 3)
	assert_eq((list.get_child(0).get_node("%NameLabel") as Label).text, "Kupferbarren")
	assert_eq((list.get_child(0).get_node("%OwnedLabel") as Label).text, "×4")
	assert_eq((list.get_child(1).get_node("%NameLabel") as Label).text, "Eisenbarren")
	assert_eq((list.get_child(1).get_node("%OwnedLabel") as Label).text, "×0")


func test_locked_recipes_are_faded_in_the_list_and_name_their_reason() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({}))

	var list := list_of(panel)
	assert_eq(list.get_child(0).modulate.a, 1.0, "Kupfer ist frei")
	assert_false((list.get_child(0).get_node("%LockLabel") as Label).visible)
	assert_lt(list.get_child(1).modulate.a, 1.0, "Eisen braucht Krypta Stufe 1")
	assert_eq((list.get_child(1).get_node("%LockLabel") as Label).text, "Schaffe Krypta Stufe 1")
	assert_lt(list.get_child(2).modulate.a, 1.0, "Mithril ist noch gesperrt")
	assert_eq((list.get_child(2).get_node("%LockLabel") as Label).text, "Noch nicht verfügbar.")


func test_clearing_the_first_crypt_tier_unlocks_iron_in_the_open_panel() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({}))

	clear_crypt()

	var list := list_of(panel)
	assert_eq(list.get_child(1).modulate.a, 1.0, "Eisen ist frei")
	assert_false((list.get_child(1).get_node("%LockLabel") as Label).visible)
	assert_lt(list.get_child(2).modulate.a, 1.0, "Mithril bleibt gesperrt")


# Auswahl und Detail


func test_without_a_choice_the_hint_is_shown_instead_of_the_detail() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({}))

	assert_false(detail_of(panel).visible)
	var hint := panel.get_node("%RecipeLayout").get_node("%HintLabel") as Label
	assert_eq(hint.text, "Wähle links einen Barren aus, um das Material zu sehen.")


func test_choosing_a_recipe_shows_its_detail() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 4}))

	choose(panel, "smelt_ingot_copper")

	assert_true(detail_of(panel).visible)
	assert_eq(detail_header_text(panel, "NameLabel"), "Kupferbarren")
	assert_null(detail_of(panel).get_node_or_null("%RewardLabel"), "keine XP-Belohnung mehr")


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


func test_a_locked_recipe_names_its_reason_next_to_the_button() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_iron": 10}))

	choose(panel, "smelt_ingot_iron")

	assert_true(craft_button_of(panel).disabled)
	assert_eq((detail_of(panel).get_node("%BlockedLabel") as Label).text, "Schaffe Krypta Stufe 1")
	assert_eq(detail_header_text(panel, "LockLabel"), "Schaffe Krypta Stufe 1")


func test_iron_can_be_made_once_the_first_crypt_tier_is_cleared() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_iron": 10}))
	choose(panel, "smelt_ingot_iron")

	clear_crypt()

	assert_false(craft_button_of(panel).disabled)
	craft_button_of(panel).pressed.emit()
	assert_eq(GameState.save_data.holdings.count_of("ingot_iron"), 1)


func test_the_detail_follows_the_inventory() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 9}))
	choose(panel, "smelt_ingot_copper")
	assert_true(craft_button_of(panel).disabled)

	GameState.collect_dungeon_loot({"raw_ore_copper": 1})

	assert_false(craft_button_of(panel).disabled, "10 Erz reichen jetzt")
