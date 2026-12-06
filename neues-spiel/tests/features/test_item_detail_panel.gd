extends ItemDetailPanelTestCase

# Das Detail-Fenster zeigt für das per Rechtsklick gewählte Item (Beschluss 39) Name, Qualität und
# Werte und bietet Einschmelzen, Verkaufen und Zerstören. Das Panel liest nur den `GameState`
# (PATTERNS 21 und 23); die Werte rechnet `CharacterStats.compute_item_stats` (dieselbe Skalierung
# wie die Endwerte). Texte stehen in der `ItemDetailUiConfig`. Das Verbessern ist mit dem Item-Umbau
# entfallen (PRD Item-Affixe 5): keine Stufe, keine Kosten, kein Knopf.
#
# Erwartete Werte: siehe `ItemDetailPanelTestCase`.

# Ohne Auswahl


func test_the_panel_has_its_title() -> void:
	var panel := build_panel()

	assert_eq((panel.get_node("%TitledPanel") as TitledPanel).title, "Item")


func test_the_panel_has_the_width_of_the_config() -> void:
	var panel := build_panel()

	assert_eq(panel.custom_minimum_size.x, 340.0)


func test_without_a_choice_the_panel_explains_how_to_choose() -> void:
	start_with_hat()
	var panel := build_panel()

	assert_true(is_shown(panel, "NoSelectionLabel"))
	assert_eq(
		label_text(panel, "NoSelectionLabel"), "Rechtsklick auf ein Item zeigt seine Details."
	)
	assert_false(is_shown(panel, "Content"))


func test_before_the_game_is_loaded_the_panel_shows_the_hint_and_does_not_fail() -> void:
	var panel := build_panel()

	panel.show_selection(HAT)

	assert_true(is_shown(panel, "NoSelectionLabel"))
	assert_false(is_shown(panel, "Content"))


func test_a_choice_that_is_in_no_grid_shows_the_hint() -> void:
	start_with_hat()
	var panel := build_panel()

	panel.show_selection("no-such-instance")

	assert_true(is_shown(panel, "NoSelectionLabel"))
	assert_false(is_shown(panel, "Content"))


func test_an_empty_choice_shows_the_hint_again() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	panel.show_selection("")

	assert_true(is_shown(panel, "NoSelectionLabel"))
	assert_false(is_shown(panel, "Content"))


# Mit Auswahl


func test_a_chosen_item_shows_its_name() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_false(is_shown(panel, "NoSelectionLabel"))
	assert_true(is_shown(panel, "Content"))
	assert_eq(label_text(panel, "NameLabel"), "Warlock-Helm")


func test_an_item_in_the_storage_can_be_chosen_too() -> void:
	start_with_hat()
	var panel := build_panel()

	panel.show_selection(RING)

	assert_eq(label_text(panel, "NameLabel"), "Warlock-Ring")


func test_choosing_another_item_replaces_the_content() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	panel.show_selection(RING)

	assert_eq(label_text(panel, "NameLabel"), "Warlock-Ring")
	assert_eq(stat_lines(panel).size(), 2, "Krit-Chance und Abklingzeit des Rings")


func test_the_heading_of_the_values_is_in_capitals() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_true(is_shown(panel, "StatsHeading"))
	assert_eq(label_text(panel, "StatsHeading"), "WERTE")


func test_the_values_are_the_rolled_values_of_the_piece() -> void:
	# Warlock-Helm: Grundwert Leben T6, Wurf 0 = 6 * 1,5 = 9 Leben; normale Qualität, kein Rahmen.
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_true(is_shown(panel, "AffixBlock"))
	assert_false(is_shown(panel, "StatList"), "kein Wert doppelt")
	assert_eq(
		stat_lines(panel),
		["Leben +9 (T6, 9–23)", "Lebensregeneration +0,04/s (T6, 0,04–0,1)"] as Array[String]
	)


func test_a_frame_without_values_shows_no_empty_values_section() -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create("frame-1", "copper_setting_frame", 6, 0, 0))
	start_game_with(base.with_storage_grid(storage))
	var panel := build_panel()

	panel.show_selection("frame-1")

	assert_true(is_shown(panel, "Content"))
	assert_false(is_shown(panel, "StatsHeading"), "keine Überschrift über einer leeren Liste")
	assert_false(is_shown(panel, "StatList"))
	assert_false(is_shown(panel, "AffixBlock"))


func test_nothing_of_the_upgrade_is_left_in_the_panel() -> void:
	start_with_hat({"ingot_iron": 9})
	var panel := build_panel_with_hat_selected()

	for removed_name: String in [
		"LevelLabel", "LevelPips", "UpgradeButton", "Materials", "CostHeading", "MaxLevelLabel"
	]:
		assert_null(panel.get_node_or_null("%" + removed_name), removed_name)


# Signale des GameState (je Verbindung ein Test)


func test_the_panel_follows_grid_changed_when_the_item_leaves() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	var no_items: Array[GridItemEntry] = []
	GameState.save_data = GameState.save_data.with_active_grid(no_items)

	GameState.grid_changed.emit()

	assert_true(is_shown(panel, "NoSelectionLabel"), "nichts mehr gewählt")
	assert_false(is_shown(panel, "Content"))


func test_the_panel_follows_the_load_state() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	GameState.save_data = null
	GameState.load_state = GameState.LoadState.NOT_LOADED

	GameState.load_state_changed.emit(GameState.LoadState.NOT_LOADED)

	assert_true(is_shown(panel, "NoSelectionLabel"))
