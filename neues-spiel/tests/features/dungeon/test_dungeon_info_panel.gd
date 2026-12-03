extends UiStateTestCase

# Neu (PRD Fähigkeiten-Upgrades 11.2, 11.5 und 17.21): Die Info-Box zeigt den Inhalt des Builders:
# Titel, Abschnitte mit Überschrift, Nachteile in gedämpftem Orange, Affixe mit Farbpunkt, Items
# mit Symbol; die Liste der Upgrades startet eingeklappt. Das angepinnte Fenster hat "Schließen".

const PanelScene = preload("res://src/features/dungeon/info/dungeon_info_panel.tscn")
const PopupScene = preload("res://src/features/dungeon/info/dungeon_info_popup.tscn")

var _texts: DungeonInfoUiConfig


func before_each() -> void:
	super.before_each()
	_texts = load("res://src/config/dungeon/dungeon_info_ui_config.tres") as DungeonInfoUiConfig


func _data() -> DungeonInfoData:
	var data := DungeonInfoData.new()
	data.title = "Krypta · Stufe 2"
	var rules := InfoSection.create("Regeln", InfoSection.Category.OVERVIEW)
	rules.add(InfoLine.create("Überlebe 5:00 Minuten"))
	rules.add(InfoLine.create("Lebensraub halbiert", InfoLine.Tone.WORSE))
	rules.add(InfoLine.create("Mehr Tempo", InfoLine.Tone.BETTER))
	data.add_section(rules)
	var affixes := InfoSection.create("Elite-Gegner", InfoSection.Category.AFFIXES)
	affixes.add(InfoLine.create("Explosiv: knallt").with_swatch(Color.RED))
	data.add_section(affixes)
	var upgrades := InfoSection.create("Normal", InfoSection.Category.UPGRADES)
	upgrades.add(InfoLine.create("Glühende Macht"))
	data.add_section(upgrades)
	return data


func _build_panel() -> DungeonInfoPanel:
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonInfoPanel
	panel.show_info(_data())
	return panel


func test_the_panel_shows_the_title_and_the_sections_in_order() -> void:
	var panel := _build_panel()

	assert_eq((panel.get_node("%TitleLabel") as Label).text, "Krypta · Stufe 2")
	assert_eq(panel.get_section_headings(), ["Regeln", "Elite-Gegner", "Normal"] as Array[String])
	assert_eq(
		panel.get_line_texts("Regeln"),
		["Überlebe 5:00 Minuten", "Lebensraub halbiert", "Mehr Tempo"] as Array[String]
	)


func test_the_panel_is_as_wide_as_the_config_says() -> void:
	var panel := _build_panel()

	assert_eq(panel.custom_minimum_size.x, float(_texts.panel_width_px))


func test_a_disadvantage_is_muted_orange_and_an_improvement_green_not_only_by_color() -> void:
	var panel := _build_panel()
	var rules_box := panel.find_section_box("Regeln")
	var rows := (rules_box.get_meta(&"lines") as VBoxContainer).get_children()

	var worse := rows[1].get_node("Text") as Label
	var better := rows[2].get_node("Text") as Label
	assert_eq(worse.get_theme_color(&"font_color"), _texts.worse_color)
	assert_eq(better.get_theme_color(&"font_color"), _texts.better_color)
	assert_ne(worse.text, "", "der Text steht immer da, die Farbe ist nur Zusatz")


func test_an_affix_has_a_colored_dot_before_its_text() -> void:
	var panel := _build_panel()
	var affix_box := panel.find_section_box("Elite-Gegner")
	var row := (affix_box.get_meta(&"lines") as VBoxContainer).get_child(0)

	var swatch := row.get_child(0) as ColorRect
	assert_eq(swatch.color, Color.RED)
	assert_eq(swatch.custom_minimum_size, Vector2.ONE * _texts.swatch_size_px)


func test_showing_again_replaces_the_sections() -> void:
	var panel := _build_panel()
	var other := DungeonInfoData.new()
	other.title = "Turm · Stufe 1"
	var only := InfoSection.create("Regeln", InfoSection.Category.OVERVIEW)
	only.add(InfoLine.create("Besiege den Boss"))
	other.add_section(only)

	panel.show_info(other)
	await get_tree().process_frame

	assert_eq(panel.get_section_headings(), ["Regeln"] as Array[String])


func test_a_line_with_a_tooltip_gets_a_marker_that_explains_it() -> void:
	var panel := _build_panel()
	var data := DungeonInfoData.new()
	var terms := InfoSection.create("Begriffe", InfoSection.Category.TERMS)
	terms.add(InfoLine.create("AOE-Radius: Größe").with_tooltip("Betrifft: Feuerwelle"))
	terms.add(InfoLine.create("Ohne Erklärung"))
	data.add_section(terms)

	panel.show_info(data)

	var marker := panel.find_term_marker("AOE-Radius: Größe")
	assert_not_null(marker)
	assert_eq(marker.text, "i")
	assert_eq(marker.tooltip_text, "Betrifft: Feuerwelle")
	assert_null(panel.find_term_marker("Ohne Erklärung"))


func test_the_panel_shows_only_the_chosen_pages() -> void:
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonInfoPanel

	panel.show_info(_data(), [InfoSection.Category.UPGRADES] as Array[InfoSection.Category])

	assert_eq(panel.get_section_headings(), ["Normal"] as Array[String])


func test_the_wide_window_spreads_the_sections_over_columns() -> void:
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonInfoPanel
	panel.is_wide = true
	panel.column_count = 2

	panel.show_info(_data())

	assert_eq(panel.get_node("%Sections").get_child_count(), 2)
	assert_eq(panel.get_section_headings().size(), 3)
	for column in panel.get_node("%Sections").get_children():
		assert_gt(column.get_child_count(), 0, "jede Spalte hat einen Abschnitt")


func test_the_popup_has_a_navigation_with_a_button_per_page_and_shows_the_chosen_page() -> void:
	var popup := add_child_autofree(PopupScene.instantiate()) as DungeonInfoPopup

	popup.show_info(_data())

	assert_eq(popup.get_navigation_labels(), ["Überblick", "Upgrades", "Affixe"] as Array[String])
	assert_eq(popup.get_panel().get_section_headings(), ["Regeln"] as Array[String])
	popup.select_category(InfoSection.Category.UPGRADES)
	assert_eq(popup.get_panel().get_section_headings(), ["Normal"] as Array[String])


func test_the_popup_shows_the_box_and_the_close_button_hides_it() -> void:
	var popup := add_child_autofree(PopupScene.instantiate()) as DungeonInfoPopup

	popup.show_info(_data())

	assert_true(popup.visible)
	assert_eq(popup.get_close_button().text, "Schließen")
	assert_gte(popup.get_close_button().custom_minimum_size.y, 44.0)
	popup.get_close_button().pressed.emit()
	assert_false(popup.visible)


# PRD GUI-Untermenüs P16: Eine Zeile mit Taste steht als Tabellenzeile da: links die Taste als
# Plakette in einer Spalte fester Breite, rechts die Wirkung.


func _key_panel() -> DungeonInfoPanel:
	var data := DungeonInfoData.new()
	var controls := InfoSection.create("Steuerung", InfoSection.Category.FIRST_STEPS)
	controls.add(InfoLine.create("Ohne Taste"))
	controls.add(InfoLine.create("W: hoch").with_key("W", "hoch"))
	controls.add(InfoLine.create("Linksklick: Feuer").with_key("Linksklick", "Feuer"))
	data.add_section(controls)
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonInfoPanel
	panel.show_info(data)
	return panel


func test_a_key_line_shows_the_key_as_a_plaque_and_the_effect_beside_it() -> void:
	var panel := _key_panel()

	assert_eq(panel.get_line_texts("Steuerung"), ["Ohne Taste", "hoch", "Feuer"] as Array[String])
	var rows := (
		(panel.find_section_box("Steuerung").get_meta(&"lines") as VBoxContainer).get_children()
	)
	assert_null(rows[0].get_node_or_null("Key"), "ohne Taste keine Plakette")
	for row_index: int in [1, 2]:
		var cell := rows[row_index].get_node("Key") as Control
		var cap := cell.get_child(0) as Label
		assert_eq(cap.theme_type_variation, &"KeyCapLabel")
		assert_eq(cell.custom_minimum_size.x, float(_texts.key_column_width_px))
		assert_gte(cap.custom_minimum_size.x, float(_texts.key_cap_min_width_px))
	assert_eq(((rows[1].get_node("Key") as Control).get_child(0) as Label).text, "W")


func test_the_key_column_is_equally_wide_so_the_effects_line_up() -> void:
	var panel := _key_panel()
	await wait_physics_frames(2)

	var rows := (
		(panel.find_section_box("Steuerung").get_meta(&"lines") as VBoxContainer).get_children()
	)
	var short_text := rows[1].get_node("Text") as Control
	var long_text := rows[2].get_node("Text") as Control
	assert_almost_eq(short_text.global_position.x, long_text.global_position.x, 0.5)
	var long_cap := (rows[2].get_node("Key") as Control).get_child(0) as Control
	assert_lte(long_cap.size.x, float(_texts.key_column_width_px), "Linksklick passt in die Spalte")


func test_a_key_plaque_is_readable() -> void:
	var panel := _key_panel()
	var rows := (
		(panel.find_section_box("Steuerung").get_meta(&"lines") as VBoxContainer).get_children()
	)
	var cap := (rows[1].get_node("Key") as Control).get_child(0) as Label

	var style := cap.get_theme_stylebox(&"normal") as StyleBoxFlat
	assert_not_null(style, "Plakette hat einen Kasten")
	assert_gt(style.border_width_bottom, 0, "Plakette hat einen Rand")
	var text_color := cap.get_theme_color(&"font_color")
	assert_gte(_contrast(text_color, style.bg_color), 4.5)


func test_the_config_checks_the_key_column() -> void:
	var broken := _texts.duplicate() as DungeonInfoUiConfig
	broken.key_column_width_px = 0
	broken.key_cap_min_width_px = 0

	assert_eq(broken.validate().size(), 2)


func _contrast(first: Color, second: Color) -> float:
	var first_luminance := first.srgb_to_linear().get_luminance()
	var second_luminance := second.srgb_to_linear().get_luminance()
	return (
		(maxf(first_luminance, second_luminance) + 0.05)
		/ (minf(first_luminance, second_luminance) + 0.05)
	)
