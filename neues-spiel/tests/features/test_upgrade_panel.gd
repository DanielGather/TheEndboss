extends UpgradePanelTestCase

# Portiert aus UpgradePanel.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): das
# Verbessern-Fenster zeigt für das per Rechtsklick gewählte Item (Beschluss 39) die aktuelle Stufe,
# die nächste Stufe (Zuwachs, Gesamtbonus, die Werte danach), die Kosten mit der vorhandenen Menge
# und den Knopf "Verbessern". Das Panel liest nur den `GameState` (PATTERNS 21 und 23): Den Grund,
# warum ein Verbessern nicht geht, fragt es mit `GameState.check_item_upgrade`; die Werte danach
# rechnet `CharacterStats.compute_item_stats` (dieselbe Skalierung wie die Endwerte). Texte stehen
# in der `UpgradeUiConfig`. Das Verbessern selbst steht in test_upgrade_panel_actions.gd.
#
# Erwartete Werte: siehe `UpgradePanelTestCase`.

# Ohne Auswahl


func test_the_panel_has_the_title_of_the_reference_project() -> void:
	var panel := build_panel()

	assert_eq((panel.get_node("%TitledPanel") as TitledPanel).title, "Verbessern")


func test_the_panel_has_the_width_of_the_config() -> void:
	var panel := build_panel()

	assert_eq(panel.custom_minimum_size.x, 340.0)


func test_without_a_choice_the_panel_explains_how_to_choose() -> void:
	start_with_hat()
	var panel := build_panel()

	assert_true(is_shown(panel, "NoSelectionLabel"))
	assert_eq(
		label_text(panel, "NoSelectionLabel"), "Rechtsklick auf ein Item, um es zu verbessern."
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
	start_with_hat({}, {HAT: 2})
	var panel := build_panel_with_hat_selected()

	panel.show_selection(RING)

	assert_eq(label_text(panel, "NameLabel"), "Warlock-Ring")
	assert_eq(label_text(panel, "LevelLabel"), "Stufe 0 / 3")


func test_an_unimproved_item_is_on_level_zero_without_a_bonus() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "LevelLabel"), "Stufe 0 / 3")


func test_an_improved_item_shows_level_and_total_bonus() -> void:
	# Stufe 2 = +5 % + 5 % = +10 %.
	start_with_hat({}, {HAT: 2})
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "LevelLabel"), "Stufe 2 / 3 · +10 % auf alle Werte")


func test_the_headings_are_in_capitals_like_the_reference_does() -> void:
	# index.css, .upgrade-panel__heading: text-transform: uppercase.
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "NextStepHeading"), label_text(panel, "NextStepHeading").to_upper())
	assert_eq(label_text(panel, "CostHeading"), "KOSTEN")


func test_the_next_step_names_its_bonus_and_the_total_after_it() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "NextStepHeading"), "NÄCHSTE STUFE: +5 % (GESAMT +5 %)")


func test_the_next_step_after_the_first_adds_up() -> void:
	start_with_hat({}, {HAT: 1})
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "NextStepHeading"), "NÄCHSTE STUFE: +5 % (GESAMT +10 %)")


func test_the_values_show_now_and_after_the_next_step() -> void:
	# Warlock-Helm (9 Leben) auf Stufe 1 (+5 %): 9 * 1,05 = 9,45 Leben (PRD GUI-Untermenüs P1:
	# jetzt → danach).
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	var lines := stat_lines(panel)
	assert_gt(lines.size(), 0, "die gewürfelten Werte des Stücks stehen da")
	if lines.is_empty():
		return
	assert_eq(lines[0], "Leben: +9 → +9,45")
	assert_true(is_shown(panel, "StatChanges"))
	assert_false(is_shown(panel, "StatList"))


func test_the_values_after_a_later_step_grow() -> void:
	# Stufe 2 (+10 %) -> 3 (+15 %): 9 * 1,1 = 9,9 und 9 * 1,15 = 10,35 Leben.
	start_with_hat({}, {HAT: 2})
	var panel := build_panel_with_hat_selected()

	var lines := stat_lines(panel)
	assert_gt(lines.size(), 0, "die gewürfelten Werte des Stücks stehen da")
	if lines.is_empty():
		return
	assert_eq(lines[0], "Leben: +9,9 → +10,35")


func test_the_cost_of_the_next_step_shows_owned_and_needed() -> void:
	start_with_hat({"ingot_iron": 1})
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "CostHeading"), "KOSTEN")
	assert_eq(cost_lines(panel), ["Eisenbarren 2 nötig · 1 da"] as Array[String])


func test_missing_material_is_shown_in_red() -> void:
	start_with_hat({"ingot_iron": 1})
	var panel := build_panel_with_hat_selected()

	var amount_label := panel.get_node("%Materials").get_child(0).get_node("%AmountLabel") as Label
	assert_eq(amount_label.theme_type_variation, &"DangerLabel")


func test_the_cost_follows_the_step() -> void:
	# Stufe 1 -> 2 kostet 4 Eisenbarren.
	start_with_hat({"ingot_iron": 5}, {HAT: 1})
	var panel := build_panel_with_hat_selected()

	assert_eq(cost_lines(panel), ["Eisenbarren 4 nötig · 5 da"] as Array[String])
