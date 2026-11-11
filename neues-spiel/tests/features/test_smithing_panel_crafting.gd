extends SmithingPanelTestCase

# Neu, ohne TS-Vorlage: das Herstellen im Schmiede-Fenster. Der Knopf ruft
# `GameState.craft_smithing_recipe`; das Panel zeigt danach die neuen Zahlen und eine Meldung. Das
# Stück landet im Lager (nicht im Inventar), die Zahl "Im Besitz" zählt beide Raster.
#
# Erwartete Zahlen aus `smithingRecipes.config.ts` und der Schmiede-Kurve: craft_iron_hat = 3
# Kupferbarren, Level 1, 30 XP, Ergebnis Kupferhut (iron_hat); Level 2 beginnt bei 60 XP. Ein neuer
# Charakter hat schon einen Kupferhut im Lager (Starter-Item). Aufbau und Anzeige:
# test_smithing_panel.gd.


func test_pressing_make_crafts_the_piece_into_the_storage_with_xp() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 4}))
	choose(panel, "craft_iron_hat")

	craft_button_of(panel).pressed.emit()

	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 1, "3 Barren verbraucht")
	var storage_ids: Array[String] = []
	for grid_entry in GameState.save_data.storage_grid:
		storage_ids.append(grid_entry.instance_id)
	assert_has(storage_ids, "crafted-0")
	assert_eq(GameState.save_data.skills.get_progress(Skills.SkillType.SMITHING).xp, 30)
	assert_eq(repository.saved_documents.size(), 1, "gespeichert")


func test_after_making_the_panel_shows_the_new_numbers() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 3}))
	choose(panel, "craft_iron_hat")

	craft_button_of(panel).pressed.emit()

	assert_eq(badge_text(panel, "XpDetailLabel"), "30 / 60 XP")
	assert_eq(detail_header_text(panel, "OwnedLabel"), "Im Besitz: 2", "Starter-Hut und neuer Hut")
	assert_true(craft_button_of(panel).disabled, "die Barren sind aufgebraucht")
	assert_eq((list_of(panel).get_child(0).get_node("%OwnedLabel") as Label).text, "×2")


func test_a_successful_make_is_confirmed() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 3}))
	choose(panel, "craft_iron_hat")

	craft_button_of(panel).pressed.emit()

	assert_eq(feedback_text_of(panel), "Kupferhut hergestellt, +30 XP.")
	var feedback := detail_of(panel).get_node("%FeedbackLabel") as Label
	assert_eq(feedback.theme_type_variation, &"AccentLabel")


func test_a_refused_make_shows_the_message_of_the_domain_and_changes_nothing() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	choose(panel, "craft_iron_hat")
	var state_before := GameState.save_data

	# Der Knopf ist aus; das Signal des Details umgeht ihn (z. B. ein veralteter Klick).
	detail_of(panel).craft_requested.emit("craft_iron_hat")

	assert_eq(feedback_text_of(panel), "Nicht genug Material")
	assert_same(GameState.save_data, state_before)
	assert_eq(repository.saved_documents.size(), 0, "nichts gespeichert")
	var feedback := detail_of(panel).get_node("%FeedbackLabel") as Label
	assert_eq(feedback.theme_type_variation, &"DangerLabel")


func test_a_refused_make_with_a_full_storage_loses_no_material() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_full_storage({"ingot_copper": 3}))
	choose(panel, "craft_iron_hat")

	detail_of(panel).craft_requested.emit("craft_iron_hat")

	assert_eq(feedback_text_of(panel), "Das Lager ist voll")
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 3)


func test_choosing_another_recipe_clears_the_message() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 3}))
	choose(panel, "craft_iron_hat")
	craft_button_of(panel).pressed.emit()

	choose(panel, "craft_copper_boots")

	assert_false((detail_of(panel).get_node("%FeedbackLabel") as Label).visible)


func test_leveling_up_changes_the_badge() -> void:
	var panel := build_panel()
	# 40 XP + 30 XP aus dem Herstellen = 70 XP: Level 2 beginnt bei 60, 10 von 120 XP zu Level 3.
	start_game_with(new_character_with_smithing(1, 40, {"ingot_copper": 3}))
	choose(panel, "craft_iron_hat")

	craft_button_of(panel).pressed.emit()

	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 2")
	assert_eq(badge_text(panel, "XpDetailLabel"), "10 / 120 XP")


func test_a_level_up_does_not_clear_the_message() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_smithing(1, 40, {"ingot_copper": 3}))
	choose(panel, "craft_iron_hat")

	craft_button_of(panel).pressed.emit()

	assert_eq(feedback_text_of(panel), "Kupferhut hergestellt, +30 XP.")


func test_the_panel_shows_a_new_character_after_a_reset() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_smithing(2, 70, {"ingot_copper": 3}))

	GameState.reset_progress()

	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 1")
	assert_eq(badge_text(panel, "XpDetailLabel"), "0 / 60 XP")
