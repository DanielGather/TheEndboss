extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Juwelier 8 und 9.4), nach dem Muster von test_smithing_panel.gd und
# test_smithing_panel_crafting.gd: das Juwelier-Fenster mit Skill-Stand, Rezeptliste, Detail
# (Formvorschau, Boni, Material) und dem Herstellen-Knopf.
#
# Erwartete Werte aus der Config: craft_copper_wedge_frame = 30 Kupferbarren, Level 1, 15 XP,
# Ergebnis "Kupferner Keilrahmen" mit +10 % und weiteren +10 % bei vollem Rahmen, 9 Bonusfelder.
# Level 2 beginnt (Kurve der Schmiede) bei 60 XP.

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")
const RECIPE_ID: String = "craft_copper_wedge_frame"


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _detail(panel: JewelcraftingPanel) -> JewelcraftingRecipeDetail:
	return panel.get_node("%Detail") as JewelcraftingRecipeDetail


func _label(panel: JewelcraftingPanel, node_name: String) -> Label:
	return _detail(panel).get_node("%" + node_name) as Label


func _choose(panel: JewelcraftingPanel) -> void:
	var list := panel.get_node("%RecipeList") as RecipeList
	var entry := list.get_child(0) as RecipeListEntry
	assert_eq(entry.get_recipe_id(), RECIPE_ID)
	(entry.get_node("%Frame") as Button).pressed.emit()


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


func test_the_list_shows_the_wedge_frame() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	var list := panel.get_node("%RecipeList") as RecipeList

	assert_eq(list.get_child_count(), 1)
	assert_eq((list.get_child(0) as RecipeListEntry).get_recipe_id(), RECIPE_ID)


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
	assert_eq(_label(panel, "RewardLabel").text, "Belohnung: +15 XP")


func test_the_button_is_off_with_a_reason_when_the_material_is_missing() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 29}))

	_choose(panel)

	assert_true(_craft_button(panel).disabled)
	assert_eq(_label(panel, "BlockedLabel").text, "Nicht genug Material")


func test_the_button_is_on_with_30_ingots() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 30}))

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
	start_game_with(_character({"ingot_copper": 30}).with_storage_grid(full_storage))

	_choose(panel)

	assert_true(_craft_button(panel).disabled)
	assert_eq(_label(panel, "BlockedLabel").text, "Das Lager ist voll")


func test_pressing_make_crafts_the_frame_into_the_storage_with_xp() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 35}))
	_choose(panel)

	_craft_button(panel).pressed.emit()

	assert_eq(GameState.save_data.inventory["ingot_copper"], 5)
	var found_frame := false
	for grid_entry in GameState.save_data.storage_grid:
		found_frame = found_frame or grid_entry.item_id == "copper_wedge_frame"
	assert_true(found_frame, "der Rahmen liegt im Lager")
	assert_eq(GameState.save_data.skills.jewelcrafting.xp, 15)
	assert_eq(repository.saved_documents.size(), 1)


func test_after_making_the_panel_shows_the_numbers_and_confirms() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 30}))
	_choose(panel)

	_craft_button(panel).pressed.emit()

	assert_eq(
		((panel.get_node("%SkillBadge") as Node).get_node("%XpDetailLabel") as Label).text,
		"15 / 60 XP"
	)
	assert_eq(_label(panel, "FeedbackLabel").text, "Kupferner Keilrahmen hergestellt, +15 XP.")
	assert_true(_craft_button(panel).disabled, "die Barren sind aufgebraucht")
