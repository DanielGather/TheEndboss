extends SmithingPanelTestCase

# Portiert aus SmithingPanel.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): das
# Schmiede-Fenster mit dem Skill-Stand (Name, Level, XP-Balken, "XP / XP"), links die Liste der
# herstellbaren Items nach Level sortiert, rechts (nach dem Anklicken) das Detail. Das Panel liest
# nur den `GameState` (Beschluss 35: `refresh()` einmal in `_ready()` und danach bei jedem Signal;
# vor dem Laden "noch nicht geladen"). Die Besitz-Zahlen zählen wie in der Referenz die Stücke im
# aktiven Raster und im Lager zusammen (`count_items_in_grids`). Das Herstellen und die Meldungen:
# `test_smithing_panel_crafting.gd` und `test_smithing_panel_messages.gd`.
#
# Erwartete Zahlen aus der Config gerechnet: Ein neuer Charakter hat im Lager einen Kupferhut
# (iron_hat), Kupferhandschuhe und Kupferstiefel. Die Schmiede-Kurve (`smithing.tres`) braucht
# 60 XP bis Level 2 und weitere 120 bis Level 3: Mit 70 XP auf Level 2 sind 10 von 120 XP geschafft.

# Vor dem Laden


func test_before_the_game_is_loaded_the_panel_says_so_and_hides_the_content() -> void:
	var panel := build_panel()

	var not_loaded := panel.get_node("%NotLoadedLabel") as Label
	assert_true(not_loaded.visible)
	assert_eq(not_loaded.text, "Der Spielstand ist noch nicht geladen.")
	assert_false((panel.get_node("%LoadedContent") as Control).visible)


func test_after_loading_the_content_is_shown() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({}))

	assert_false((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_true((panel.get_node("%LoadedContent") as Control).visible)


func test_a_panel_built_after_the_game_started_shows_the_state_at_once() -> void:
	start_game_with(new_character_with_smithing(2, 70, {}))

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


func test_the_title_comes_from_the_config() -> void:
	var panel := build_panel()

	assert_eq((panel.get_node("%TitledPanel") as TitledPanel).title, "Schmiede")


# Skill-Stand und Liste


func test_the_skill_badge_shows_the_smithing_state() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_smithing(2, 70, {}))

	assert_eq(badge_text(panel, "NameLabel"), "Schmiede")
	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 2")
	assert_eq(badge_text(panel, "XpDetailLabel"), "10 / 120 XP")


func test_a_new_character_starts_at_level_one_without_xp() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({}))

	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 1")
	assert_eq(badge_text(panel, "XpDetailLabel"), "0 / 60 XP")


func test_the_badge_follows_smithing_and_not_smelting() -> void:
	var panel := build_panel()
	var skills := SkillSet.create(SkillProgress.create(2, 70), SkillProgress.create_initial())

	start_game_with(new_character_with_inventory({}).with_skills(skills))

	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 1", "Schmelzen zählt hier nicht")


func test_the_badge_listens_to_the_signal_of_smithing_only() -> void:
	# Jede Aktion meldet auch das Inventar; deshalb ändert der Test den Stand hinter dem Rücken des
	# Panels, damit nur das Signal `skill_changed` die Anzeige auffrischen kann.
	var panel := build_panel()
	start_game_with(new_character_with_inventory({}))
	GameState.save_data = new_character_with_smithing(3, 200, {})

	GameState.skill_changed.emit(Skills.SkillType.SMELTING)
	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 1", "das Schmelzen betrifft die Schmiede nicht")

	GameState.skill_changed.emit(Skills.SkillType.SMITHING)
	assert_eq(badge_text(panel, "LevelLabel"), "Lvl 3")


func test_the_list_shows_the_recipes_sorted_by_level_in_the_order_of_the_config() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({}))

	var names: Array[String] = []
	for entry in list_of(panel).get_children():
		names.append((entry.get_node("%NameLabel") as Label).text)
	assert_eq(
		names,
		(
			[
				"Kupferhut",
				"Kupferschultern",
				"Kupferhandschuhe",
				"Kupferbeinschienen",
				"Kupferstiefel",
				"Kupferstab des Lehrmeisters",
				"Eisenhelm",
				"Eisenschultern",
				"Eisenhandschuhe",
				"Eisenbeinschienen",
				"Eisenstab der Resonanz",
				"Eisenstab der Salve",
				"Eisenstiefel",
			]
			as Array[String]
		)
	)


func test_the_list_counts_the_pieces_in_both_grids() -> void:
	var panel := build_panel()
	# Der Kupferhut liegt im aktiven Raster (hat-1) und im Lager (Starter-Item): zusammen zwei.
	var active: Array[GridItemEntry] = [GridItemEntry.create("hat-1", "iron_hat", 0, 0, 0)]

	start_game_with(new_character_with_inventory({}).with_active_grid(active))

	var owned: Array[String] = []
	for entry in list_of(panel).get_children():
		owned.append((entry.get_node("%OwnedLabel") as Label).text)
	assert_eq(
		owned,
		(
			["×2", "×0", "×1", "×0", "×1", "×0", "×0", "×0", "×0", "×0", "×0", "×0", "×0"]
			as Array[String]
		)
	)


func test_recipes_are_sorted_by_level_and_equal_levels_keep_the_order() -> void:
	var level_three := ContentFixture.build_smithing_recipe("c", "iron_hat", "ingot_copper")
	level_three.required_level = 3
	var level_one_first := ContentFixture.build_smithing_recipe("a", "iron_hat", "ingot_copper")
	var level_two := ContentFixture.build_smithing_recipe("d", "iron_hat", "ingot_copper")
	level_two.required_level = 2
	var level_one_second := ContentFixture.build_smithing_recipe("b", "iron_hat", "ingot_copper")
	var recipes: Array[SmithingRecipeDef] = [
		level_three, level_one_first, level_two, level_one_second
	]

	var sorted_recipes := SmithingPanel.sort_recipes_by_level(recipes)

	var sorted_ids: Array[String] = []
	for recipe in sorted_recipes:
		sorted_ids.append(recipe.id)
	assert_eq(sorted_ids, ["a", "b", "d", "c"] as Array[String])
	assert_eq(recipes[0], level_three, "die übergebene Liste bleibt unverändert")


# Auswahl und Detail


func test_without_a_choice_the_hint_is_shown_instead_of_the_detail() -> void:
	var panel := build_panel()

	start_game_with(new_character_with_inventory({}))

	assert_false(detail_of(panel).visible)
	var hint := panel.get_node("%RecipeLayout").get_node("%HintLabel") as Label
	assert_eq(hint.text, "Wähle links ein Item aus, um Werte und Materialien zu sehen.")


func test_choosing_a_recipe_shows_its_detail() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 3}))

	choose(panel, "craft_iron_hat")

	assert_true(detail_of(panel).visible)
	assert_eq(detail_header_text(panel, "NameLabel"), "Kupferhut")
	assert_eq(detail_header_text(panel, "ExtraInfoLabel"), "Kopf · ")
	assert_eq(detail_header_text(panel, "OwnedLabel"), "Im Besitz: 1", "der Starter-Hut im Lager")
	assert_eq((detail_of(panel).get_node("%RewardLabel") as Label).text, "Belohnung: +30 XP")


func test_the_detail_shows_the_stats_of_the_result_from_the_config() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({}))

	choose(panel, "craft_copper_boots")

	var stat_lines: Array[String] = []
	for stat_label in detail_of(panel).get_node("%StatList").get_children():
		stat_lines.append((stat_label as Label).text)
	assert_eq(stat_lines, ["+0,15 Lebensregeneration/s", "+50 Bewegungstempo"] as Array[String])


func test_the_detail_shows_the_materials_with_the_owned_ingots() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 4}))

	choose(panel, "craft_copper_legs")

	var materials := detail_of(panel).get_node("%Materials") as RecipeMaterials
	assert_eq((materials.get_child(0).get_node("%AmountLabel") as Label).text, "4 / 5")


func test_the_chosen_recipe_is_marked_in_the_list() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({}))

	choose(panel, "craft_copper_gloves")

	assert_true((list_of(panel).get_child(2).get_node("%Frame") as Button).button_pressed)
	assert_false((list_of(panel).get_child(0).get_node("%Frame") as Button).button_pressed)


func test_the_choice_survives_a_refresh() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({}))
	choose(panel, "craft_copper_gloves")

	GameState.collect_dungeon_loot({"ingot_copper": 3})

	assert_true(detail_of(panel).visible)
	assert_eq(detail_header_text(panel, "NameLabel"), "Kupferhandschuhe")
	assert_true((list_of(panel).get_child(2).get_node("%Frame") as Button).button_pressed)


func test_the_detail_follows_the_inventory() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	choose(panel, "craft_iron_hat")
	assert_true(craft_button_of(panel).disabled)

	GameState.collect_dungeon_loot({"ingot_copper": 1})

	assert_false(craft_button_of(panel).disabled, "3 Barren reichen jetzt")


func test_the_detail_follows_the_storage() -> void:
	# Im Lager ist genau ein Block von 2 x 2 Zellen frei (der Hut ist 2 x 2). Schiebt der Spieler
	# einen Ring in diesen Block, passt der Hut nicht mehr: Nur das Raster hat sich geändert.
	var panel := build_panel()
	var free_block: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)
	]
	start_game_with(new_character_with_full_storage({"ingot_copper": 3}, free_block))
	choose(panel, "craft_iron_hat")
	assert_false(craft_button_of(panel).disabled, "der Hut passt in den freien Block")

	var ring_into_the_block := GridMove.create(
		"filler-2-0", GridLayouts.GridName.STORAGE, GridPlacement.create(0, 0, 0)
	)
	var outcome := GameState.move_grid_item(ring_into_the_block)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_true(craft_button_of(panel).disabled, "kein Block von 2 x 2 mehr")
	assert_eq(blocked_text_of(panel), "Das Lager ist voll")
