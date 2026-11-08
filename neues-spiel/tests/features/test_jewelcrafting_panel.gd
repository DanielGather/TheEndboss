extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Juwelier 8 und 9.4), nach dem Muster von test_smithing_panel.gd und
# test_smithing_panel_crafting.gd: das Juwelier-Fenster mit Skill-Stand, Rezeptliste, Detail
# (Formvorschau, Boni, Material) und dem Herstellen-Knopf.
#
# Erwartete Werte aus der Config: craft_copper_wedge_frame = 20 Kupferbarren, Level 1, 60 XP,
# Ergebnis "Kupferner Keilrahmen" mit +10 % und weiteren +10 % bei vollem Rahmen, 9 Bonusfelder.
# Level 2 beginnt bei 60 XP, Level 3 bei 150 XP. Schmuck: Gruppe vor den Rahmen (PRD Juwelier v2).

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")
const RECIPE_ID: String = "craft_copper_wedge_frame"


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _detail(panel: JewelcraftingPanel) -> JewelcraftingRecipeDetail:
	return panel.get_node("%Detail") as JewelcraftingRecipeDetail


func _label(panel: JewelcraftingPanel, node_name: String) -> Label:
	return _detail(panel).get_node("%" + node_name) as Label


func _entries(panel: JewelcraftingPanel) -> Array[RecipeListEntry]:
	var entries: Array[RecipeListEntry] = []
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if child is RecipeListEntry:
			entries.append(child)
	return entries


func _headings(panel: JewelcraftingPanel) -> Array[String]:
	var headings: Array[String] = []
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if child is Label:
			headings.append((child as Label).text)
	return headings


func _choose(panel: JewelcraftingPanel, recipe_id: String = RECIPE_ID) -> void:
	for entry in _entries(panel):
		if entry.get_recipe_id() == recipe_id:
			(entry.get_node("%Frame") as Button).pressed.emit()
			return
	fail_test("kein Eintrag für %s" % recipe_id)


func _craft_button(panel: JewelcraftingPanel) -> Button:
	return _detail(panel).get_node("%CraftButton") as Button


func _character(inventory: Dictionary[String, int], level: int = 1, xp: int = 0) -> SaveData:
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.JEWELCRAFTING, SkillProgress.create(level, xp)
	)
	return new_character_with_inventory(inventory).with_skills(skills)


func test_before_the_game_is_loaded_the_panel_says_so() -> void:
	var panel := _build_panel()

	assert_true((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_false((panel.get_node("%LoadedContent") as Control).visible)


func test_the_title_and_the_skill_name_are_juwelier() -> void:
	var panel := _build_panel()
	start_game_with(_character({}, 2, 70))

	assert_eq((panel.get_node("%TitledPanel") as TitledPanel).title, "Juwelier")
	assert_eq(
		((panel.get_node("%SkillBadge") as Node).get_node("%LevelLabel") as Label).text, "Lvl 2"
	)


func test_the_list_shows_the_jewelry_first() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	var entries := _entries(panel)

	assert_eq(entries.size(), 22, "3 Schmuckstücke, Keilrahmen und die 18 Rahmen des Katalogs")
	assert_eq(entries[0].get_recipe_id(), "craft_copper_ring")
	assert_eq(entries[1].get_recipe_id(), "craft_copper_necklace")
	assert_eq(entries[2].get_recipe_id(), "craft_copper_signet_ring")
	assert_eq(entries[3].get_recipe_id(), RECIPE_ID)


func test_the_list_has_a_heading_for_each_group() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	assert_eq(_headings(panel), ["SCHMUCK", "GROß", "KLEIN", "MEHRFACH"] as Array[String])


func test_a_heading_stands_right_before_the_first_frame_of_its_group() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	var children := (panel.get_node("%RecipeList") as RecipeList).get_children()

	assert_eq((children[0] as Label).text, "SCHMUCK", "zuerst die Überschrift Schmuck")
	assert_eq((children[1] as RecipeListEntry).get_recipe_id(), "craft_copper_ring")
	assert_eq((children[4] as Label).text, "GROß")
	assert_eq((children[5] as RecipeListEntry).get_recipe_id(), RECIPE_ID)
	assert_eq((children[10] as RecipeListEntry).get_recipe_id(), "craft_copper_lightning_frame")
	assert_eq((children[11] as Label).text, "KLEIN")
	assert_eq((children[12] as RecipeListEntry).get_recipe_id(), "craft_copper_setting_frame")


func test_the_recipes_are_listed_by_group_and_then_by_level() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	var recipe_ids: Array[String] = []
	for entry in _entries(panel):
		recipe_ids.append(entry.get_recipe_id())

	# Von Hand nach PRD Juwelier v2 (Abschnitt 4): je Gruppe nach Level, bei Gleichstand nach der
	# Reihenfolge im Katalog (sort_order).
	var expected_ids: Array[String] = [
		"craft_copper_ring", "craft_copper_necklace", "craft_copper_signet_ring"
	]
	var expected_frames: Array[String] = [
		# Groß
		"wedge",
		"bar",
		"crystal",
		"stairs",
		"pillar",
		"lightning",
		# Klein
		"setting",
		"rail",
		"rod",
		"angle",
		"octagon",
		"zigzag",
		"double_setting",
		"boot",
		"tee",
		"cross",
		# Mehrfach
		"diagonal_double_setting",
		"triple_setting",
		"chest_and_ring",
	]
	for frame_name in expected_frames:
		expected_ids.append("craft_copper_%s_frame" % frame_name)
	assert_eq(recipe_ids, expected_ids)


func test_choosing_a_small_frame_shows_its_own_shape_and_cost() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 10}))

	_choose(panel, "craft_copper_setting_frame")

	var preview := _detail(panel).get_node("%Preview") as FramePatternPreview
	assert_eq(preview.get_frame_cells().size(), 4)
	assert_eq(preview.get_bonus_cells().size(), 1)
	assert_eq(_label(panel, "BonusCellsLabel").text, "1 Bonusfelder")
	assert_false(_craft_button(panel).disabled, "10 Kupferbarren genügen für die Fassung")


func test_choosing_the_frame_shows_shape_bonuses_and_material() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 12}))

	_choose(panel)

	var preview := _detail(panel).get_node("%Preview") as FramePatternPreview
	assert_eq(preview.get_frame_cells().size(), 11)
	assert_eq(preview.get_bonus_cells().size(), 9)
	assert_eq(_label(panel, "BonusCellsLabel").text, "9 Bonusfelder")
	assert_eq(
		_label(panel, "PlacementBonusLabel").text, "Platzierungsbonus +10 % auf Items im Rahmen"
	)
	assert_eq(
		_label(panel, "CompleteBonusLabel").text, "Voll (alle Bonusfelder belegt): weitere +10 %"
	)
	assert_eq(_label(panel, "RewardLabel").text, "Belohnung: +60 XP")


func test_the_button_is_off_with_a_reason_when_the_material_is_missing() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 19}))

	_choose(panel)

	assert_true(_craft_button(panel).disabled)
	assert_eq(_label(panel, "BlockedLabel").text, "Nicht genug Material")


func test_the_button_is_on_with_20_ingots() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 20}))

	_choose(panel)

	assert_false(_craft_button(panel).disabled)
	assert_false(_label(panel, "BlockedLabel").visible)


func test_the_button_is_off_with_a_reason_when_the_storage_is_full() -> void:
	var panel := _build_panel()
	var storage_size := game_content.inventory_grid_config.storage_grid_size
	var full_storage: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			full_storage.append(
				GridItemEntry.create("filler-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	start_game_with(_character({"ingot_copper": 20}).with_storage_grid(full_storage))

	_choose(panel)

	assert_true(_craft_button(panel).disabled)
	assert_eq(_label(panel, "BlockedLabel").text, "Das Lager ist voll")


func test_pressing_make_crafts_the_frame_into_the_storage_with_xp() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 25}))
	_choose(panel)

	_craft_button(panel).pressed.emit()

	assert_eq(GameState.save_data.inventory["ingot_copper"], 5)
	var found_frame := false
	for grid_entry in GameState.save_data.storage_grid:
		found_frame = found_frame or grid_entry.item_id == "copper_wedge_frame"
	assert_true(found_frame, "der Rahmen liegt im Lager")
	assert_eq(GameState.save_data.skills.jewelcrafting.xp, 60)
	assert_eq(repository.saved_documents.size(), 1)


func test_after_making_the_panel_shows_the_numbers_and_confirms() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 20}))
	_choose(panel)

	_craft_button(panel).pressed.emit()

	assert_eq(
		((panel.get_node("%SkillBadge") as Node).get_node("%XpDetailLabel") as Label).text,
		"0 / 90 XP"
	)
	assert_eq(_label(panel, "FeedbackLabel").text, "Kupferner Keilrahmen hergestellt, +60 XP.")
	assert_true(_craft_button(panel).disabled, "die Barren sind aufgebraucht")


# Schmuck (PRD Juwelier v2, Abschnitt 6): Das Detail hat einen Bereich für die Werte des Items.


func test_the_detail_has_a_hidden_stats_area_for_jewelry() -> void:
	var panel := _build_panel()

	var stats_heading := _detail(panel).get_node("%StatsHeading") as Label
	var stat_list := _detail(panel).get_node("%StatList") as ItemStatList

	assert_not_null(stats_heading)
	assert_not_null(stat_list)
	assert_false(stats_heading.visible, "ohne Schmuck gewählt bleibt der Bereich weg")
	assert_false(stat_list.visible)


func test_choosing_the_copper_ring_shows_its_stats_instead_of_the_frame_parts() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 2}))

	_choose(panel, "craft_copper_ring")

	assert_true(_label(panel, "StatsHeading").visible)
	assert_eq(_label(panel, "StatsHeading").text, "WERTE")
	assert_false((_detail(panel).get_node("%Preview") as Control).visible)
	assert_eq(_label(panel, "RewardLabel").text, "Belohnung: +10 XP")
	assert_false(_craft_button(panel).disabled)


func test_the_necklace_is_locked_below_level_3_with_the_reason() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 3}, 2, 60))

	_choose(panel, "craft_copper_necklace")

	assert_true(_craft_button(panel).disabled)
	assert_eq(_label(panel, "BlockedLabel").text, "Benötigt Juwelier-Level 3")


func test_the_necklace_can_be_made_at_level_3() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 3}, 3, 150))

	_choose(panel, "craft_copper_necklace")

	assert_false(_craft_button(panel).disabled)


func test_the_locked_recipes_are_marked_in_the_list_by_level() -> void:
	var panel := _build_panel()
	start_game_with(_character({}, 3, 150))

	var locked_ids: Array[String] = []
	for entry in _entries(panel):
		if entry.modulate.a < 1.0:  # gesperrte Rezepte sind abgeblendet
			locked_ids.append(entry.get_recipe_id())

	assert_has(locked_ids, "craft_copper_signet_ring", "Level 8")
	assert_has(locked_ids, "craft_copper_lightning_frame", "Level 13")
	assert_does_not_have(locked_ids, "craft_copper_ring")
	assert_does_not_have(locked_ids, "craft_copper_necklace", "Level 3 ist erreicht")
	assert_does_not_have(locked_ids, "craft_copper_double_setting_frame", "Level 3")


func test_making_the_ring_confirms_with_its_name_and_xp() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 2}))
	_choose(panel, "craft_copper_ring")
	# Der Wurf ist echter Zufall: ohne diese Vorgabe steht bei "Gut" und besser die Stufe im Namen.
	GameState.debug_force_next_quality(ItemQuality.Tier.NORMAL, "")

	_craft_button(panel).pressed.emit()

	assert_eq(_label(panel, "FeedbackLabel").text, "Kupferring hergestellt, +10 XP.")
	assert_eq(GameState.save_data.skills.jewelcrafting.xp, 10)
	var ring_in_storage := false
	for grid_entry in GameState.save_data.storage_grid:
		ring_in_storage = ring_in_storage or grid_entry.item_id == "copper_ring"
	assert_true(ring_in_storage, "der Ring liegt im Lager")


# Die Liste hat eine eigene Spalte (Platz für die Dev-Werkzeuge der Crafting-Qualität darunter).


func test_the_recipe_list_stands_in_its_own_column_next_to_the_detail() -> void:
	var panel := _build_panel()

	var list_column := panel.get_node("%ListColumn") as VBoxContainer
	var list_scroll := panel.get_node("%ListScroll") as ScrollContainer

	assert_eq(list_scroll.get_parent(), list_column)
	assert_eq(list_column.get_parent(), panel.get_node("%RecipeLayout"))
	assert_eq((panel.get_node("%RecipeList") as RecipeList).get_parent(), list_scroll)
