extends UpgradePanelTestCase

# Neu (PRD GUI-Untermenüs P1, Nachbesserung): die feste Gliederung des Verbessern-Fensters. Kopf mit
# Name und „Art · Größe“, Stufe mit Marken, Kosten mit dem breiten Knopf „Verbessern“, bei einem
# Stab die Runen, dann „Weitere Aktionen“ und ganz unten Zerstören. Erwartete Werte: siehe
# `UpgradePanelTestCase`.


func test_the_head_names_kind_and_size_under_the_name() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "SubLabel"), "Ausrüstung · 2×2")


func test_the_level_shows_one_pip_per_step() -> void:
	start_with_hat({}, {HAT: 2})
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "LevelPips"), "●●○")
	assert_true(is_shown(panel, "LevelPips"))


func test_the_upgrade_button_spans_the_panel_right_under_the_cost() -> void:
	start_with_hat({"ingot_copper": 2})
	var panel := build_panel_with_hat_selected()

	var button := upgrade_button(panel)
	assert_eq(button.size_flags_horizontal, Control.SIZE_EXPAND_FILL)
	assert_eq(button.get_parent(), panel.get_node("%Content"))
	assert_eq(button.get_index(), panel.get_node("%Materials").get_index() + 2, "nach Höchststufe")


func test_salvage_and_sale_stand_together_under_their_heading() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "MoreHeading"), "WEITERE AKTIONEN")
	var row := panel.get_node("%SecondaryActions")
	assert_eq(panel.get_node("%SalvageButton").get_parent(), row)
	assert_eq(panel.get_node("%SellButton").get_parent(), row)


func test_destroy_stands_last_in_its_own_row() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	var destroy := panel.get_node("%DestroyButton") as Control
	assert_ne(destroy.get_parent(), panel.get_node("%SecondaryActions"))
	assert_gt(destroy.get_index(), panel.get_node("%SecondaryActions").get_index())


func test_the_panel_links_to_the_upgrade_page() -> void:
	var panel := build_panel()

	var button := panel.get_node("%EncyclopediaButton") as EncyclopediaButton
	assert_eq(button.page, InfoSection.Category.ITEM_UPGRADES)


func test_a_hat_has_no_rune_section() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_false(is_shown(panel, "RuneHeading"))
	assert_false(is_shown(panel, "RunePanel"))
