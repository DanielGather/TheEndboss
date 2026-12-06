extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Juwelier 8 und 9.4), nach dem Muster von test_smithing_panel.gd und
# test_smithing_panel_crafting.gd: das Juwelier-Fenster mit Rezeptliste, Detail
# (Formvorschau, Boni, Material) und dem Herstellen-Knopf.
#
# Erwartete Werte aus der Config: craft_copper_wedge_frame = 20 Kupferbarren,
# Ergebnis "Kupferner Keilrahmen" mit +10 % und weiteren +10 % bei vollem Rahmen, 9 Bonusfelder.
# Seit dem Abbau des Schmucks (06.12.2026) stehen in der Liste nur noch die 19 Rahmen; alle sind
# ohne Level herstellbar, XP gibt es nicht mehr (Daniel, 06.12.2026). Doppelfassung: 10 Barren.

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


func _character(inventory: Dictionary[String, int]) -> SaveData:
	return new_character_with_inventory(inventory)


func test_before_the_game_is_loaded_the_panel_says_so() -> void:
	var panel := _build_panel()

	assert_true((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_false((panel.get_node("%LoadedContent") as Control).visible)


func test_the_title_is_juwelier_and_there_is_no_skill_badge() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	assert_eq((panel.get_node("%TitledPanel") as TitledPanel).title, "Juwelier")
	assert_null(panel.get_node_or_null("%SkillBadge"))
	assert_eq(panel.find_children("*", "ProgressBar", true, false).size(), 0)
	# Das "i" bleibt rechts oben in seiner Zeile.
	var info_button := panel.get_node("%InfoButton") as Control
	assert_eq((info_button.get_parent() as BoxContainer).alignment, BoxContainer.ALIGNMENT_END)


func test_the_list_shows_the_19_frames_and_starts_with_the_wedge() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	var entries := _entries(panel)

	assert_eq(entries.size(), 19, "Keilrahmen und die 18 Rahmen des Katalogs")
	assert_eq(entries[0].get_recipe_id(), RECIPE_ID)


func test_the_list_has_a_heading_for_each_group() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	assert_eq(_headings(panel), ["GROß", "KLEIN", "MEHRFACH"] as Array[String])


func test_a_heading_stands_right_before_the_first_frame_of_its_group() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	var children := (panel.get_node("%RecipeList") as RecipeList).get_children()

	assert_eq((children[0] as Label).text, "GROß", "zuerst die Überschrift der ersten Gruppe")
	assert_eq((children[1] as RecipeListEntry).get_recipe_id(), RECIPE_ID)
	assert_eq((children[6] as RecipeListEntry).get_recipe_id(), "craft_copper_pillar_frame")
	assert_eq((children[7] as Label).text, "KLEIN")
	assert_eq((children[8] as RecipeListEntry).get_recipe_id(), "craft_copper_setting_frame")


func test_the_recipes_are_listed_by_group_and_then_by_their_order_in_the_catalog() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	var recipe_ids: Array[String] = []
	for entry in _entries(panel):
		recipe_ids.append(entry.get_recipe_id())

	# Von Hand aus den Rahmen-Configs: je Gruppe nach der Reihenfolge im Katalog (sort_order). Ein
	# Level, das früher davor sortierte, gibt es nicht mehr.
	var expected_ids: Array[String] = []
	var expected_frames: Array[String] = [
		# Groß (sort_order 0 bis 5)
		"wedge",
		"crystal",
		"stairs",
		"lightning",
		"bar",
		"pillar",
		# Klein (sort_order 1 bis 10)
		"setting",
		"rail",
		"angle",
		"octagon",
		"boot",
		"rod",
		"tee",
		"zigzag",
		"cross",
		"double_setting",
		# Mehrfach (sort_order 1 bis 3)
		"triple_setting",
		"diagonal_double_setting",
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
		_label(panel, "PlacementBonusLabel").text, "Typ gewürfelt: ein Wert +25 %, zwei je +15 %"
	)
	assert_eq(
		_label(panel, "CompleteBonusLabel").text, "Voll (alle Bonusfelder belegt): weitere +10 %"
	)
	assert_null(_detail(panel).get_node_or_null("%RewardLabel"), "keine XP-Belohnung mehr")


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
	start_game_with(
		SaveFixture.with_full_storage(_character({}), {"ingot_copper": 20}, game_content)
	)

	_choose(panel)

	assert_true(_craft_button(panel).disabled)
	assert_eq(_label(panel, "BlockedLabel").text, "Das Lager ist voll")


func test_pressing_make_crafts_the_frame_into_the_storage_without_xp() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 25}))
	_choose(panel)

	_craft_button(panel).pressed.emit()

	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 5)
	var found_frame := false
	for grid_entry in GameState.save_data.storage_grid:
		found_frame = found_frame or grid_entry.item_id == "copper_wedge_frame"
	assert_true(found_frame, "der Rahmen liegt im Lager")
	assert_eq(GameState.save_data.skills.jewelcrafting.xp, 0)
	assert_eq(repository.saved_documents.size(), 1)


func test_after_making_the_panel_shows_the_numbers_and_confirms() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 20}))
	_choose(panel)

	_craft_button(panel).pressed.emit()

	assert_eq(_label(panel, "FeedbackLabel").text, "Kupferner Keilrahmen hergestellt.")
	assert_true(_craft_button(panel).disabled, "die Barren sind aufgebraucht")


# Das Detail hat einen Bereich für die Werte eines Stücks, das kein Rahmen ist (PRD Juwelier v2,
# Abschnitt 6); bei einem Rahmen bleibt er weg.


func test_the_detail_has_a_hidden_stats_area_for_jewelry() -> void:
	var panel := _build_panel()

	var stats_heading := _detail(panel).get_node("%StatsHeading") as Label
	var stat_list := _detail(panel).get_node("%StatList") as ItemStatList

	assert_not_null(stats_heading)
	assert_not_null(stat_list)
	assert_false(stats_heading.visible, "ohne Schmuck gewählt bleibt der Bereich weg")
	assert_false(stat_list.visible)


func test_the_double_setting_can_be_made_by_a_new_character() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 10}))

	_choose(panel, "craft_copper_double_setting_frame")

	assert_false(_craft_button(panel).disabled)
	assert_false(_label(panel, "BlockedLabel").visible)


func test_no_recipe_is_locked_in_the_list_of_a_new_character() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	for entry in _entries(panel):
		assert_eq(entry.modulate.a, 1.0, entry.get_recipe_id())  # gesperrte wären abgeblendet
		assert_false((entry.get_node("%LockLabel") as Label).visible, entry.get_recipe_id())


# Die Liste hat eine eigene Spalte (Platz für die Dev-Werkzeuge der Crafting-Qualität darunter).


func test_the_recipe_list_stands_in_its_own_column_next_to_the_detail() -> void:
	var panel := _build_panel()

	var list_column := panel.get_node("%ListColumn") as VBoxContainer
	var list_scroll := panel.get_node("%ListScroll") as ScrollContainer

	assert_eq(list_scroll.get_parent(), list_column)
	assert_eq(list_column.get_parent(), panel.get_node("%RecipeLayout"))
	assert_eq((panel.get_node("%RecipeList") as RecipeList).get_parent(), list_scroll)
