extends SmeltingPanelTestCase

# Neu, ohne TS-Vorlage: das Herstellen im Schmelz-Fenster (Beschluss 20: sofort, ohne Dauer). Der
# Knopf ruft `GameState.craft_smelting_recipe`; das Panel zeigt danach die neuen Zahlen und eine
# Meldung. Zahlen aus `recipes.config.ts`: Kupferbarren = 10 Kupfererz, Level 1, 10 XP. Aufbau und
# Anzeige des Panels: test_smelting_panel.gd.


func test_pressing_make_smelts_the_ore_into_an_ingot_with_xp() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 12}))
	choose(panel, "smelt_ingot_copper")

	craft_button_of(panel).pressed.emit()

	var holdings := GameState.save_data.holdings
	assert_eq(holdings.count_of("raw_ore_copper"), 2, "10 Kupfererz verbraucht")
	assert_eq(holdings.count_of("ingot_copper"), 1)
	assert_eq(GameState.save_data.skills.get_progress(Skills.SkillType.SMELTING).xp, 10)
	assert_eq(repository.saved_documents.size(), 1, "gespeichert")


func test_after_making_the_panel_shows_the_new_numbers() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 10}))
	choose(panel, "smelt_ingot_copper")

	craft_button_of(panel).pressed.emit()

	assert_eq(badge_text(panel, "XpDetailLabel"), "10 / 50 XP")
	assert_eq(detail_header_text(panel, "OwnedLabel"), "Im Besitz: 1")
	assert_true(craft_button_of(panel).disabled, "das Erz ist aufgebraucht")
	assert_eq((list_of(panel).get_child(0).get_node("%OwnedLabel") as Label).text, "×1")


func test_a_successful_make_is_confirmed() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 10}))
	choose(panel, "smelt_ingot_copper")

	craft_button_of(panel).pressed.emit()

	assert_eq(feedback_text_of(panel), "1× Kupferbarren hergestellt, +10 XP.")


func test_a_refused_make_shows_the_reason_and_changes_nothing() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({}))
	choose(panel, "smelt_ingot_iron")
	var state_before := GameState.save_data

	# Der Knopf ist aus; das Signal des Details umgeht ihn (z. B. ein veralteter Klick).
	detail_of(panel).craft_requested.emit("smelt_ingot_iron")

	assert_eq(feedback_text_of(panel), "Benötigt Level 10.")
	assert_same(GameState.save_data, state_before)
	var feedback := detail_of(panel).get_node("%FeedbackLabel") as Label
	assert_eq(feedback.theme_type_variation, &"DangerLabel")


func test_choosing_another_recipe_clears_the_message() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 10}))
	choose(panel, "smelt_ingot_copper")
	craft_button_of(panel).pressed.emit()

	choose(panel, "smelt_ingot_iron")

	assert_false((detail_of(panel).get_node("%FeedbackLabel") as Label).visible)


func test_leveling_up_changes_the_badge() -> void:
	var panel := build_panel()
	# 40 XP + 10 XP aus dem Herstellen = 50 XP: Level 2 beginnt bei 50.
	start_game_with(new_character_with_smelting(1, 40, {"raw_ore_copper": 10}))
	choose(panel, "smelt_ingot_copper")

	craft_button_of(panel).pressed.emit()

	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 2")
	assert_eq(badge_text(panel, "XpDetailLabel"), "0 / 131 XP")


func test_the_panel_shows_a_new_character_after_a_reset() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_smelting(2, 120, {"raw_ore_copper": 10}))

	GameState.reset_progress()

	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 1")
