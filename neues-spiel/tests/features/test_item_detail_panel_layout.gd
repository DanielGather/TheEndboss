extends ItemDetailPanelTestCase

# Neu (PRD GUI-Untermenüs P1, Nachbesserung): die feste Gliederung des Detail-Fensters. Kopf mit
# Name und „Art · Größe“, die Werte, bei einem Stab die Runen, dann „Weitere Aktionen“ und ganz
# unten Zerstören. Die Seite „Verbessern“ gibt es nicht mehr; der Knopf führt zur Qualität.
# Erwartete Werte: siehe `ItemDetailPanelTestCase`.


func test_the_head_names_kind_and_size_under_the_name() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_eq(label_text(panel, "SubLabel"), "Ausrüstung · 2×2")


func test_the_values_stand_right_under_the_head() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	var heading := panel.get_node("%StatsHeading")
	assert_eq(heading.get_parent(), panel.get_node("%Content"))
	assert_eq(heading.get_index(), panel.get_node("%Header").get_index() + 1)
	assert_eq(panel.get_node("%StatList").get_index(), heading.get_index() + 1)
	assert_eq(panel.get_node("%AffixBlock").get_index(), heading.get_index() + 2)
	assert_true((panel.get_node("%AffixBlock") as Control).visible, "der Helm hat Würfe")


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


func test_the_panel_links_to_the_quality_page() -> void:
	var panel := build_panel()

	var button := panel.get_node("%EncyclopediaButton") as EncyclopediaButton
	assert_eq(button.page, InfoSection.Category.QUALITY)


func test_a_hat_has_no_rune_section() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_false(is_shown(panel, "RuneHeading"))
	assert_false(is_shown(panel, "RunePanel"))
