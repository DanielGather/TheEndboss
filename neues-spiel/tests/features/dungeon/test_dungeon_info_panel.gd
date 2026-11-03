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
	var rules := InfoSection.create("Regeln")
	rules.add(InfoLine.create("Überlebe 5:00 Minuten"))
	rules.add(InfoLine.create("Lebensraub halbiert", InfoLine.Tone.WORSE))
	rules.add(InfoLine.create("Mehr Tempo", InfoLine.Tone.BETTER))
	data.add_section(rules)
	var affixes := InfoSection.create("Elite-Gegner")
	affixes.add(InfoLine.create("Explosiv: knallt").with_swatch(Color.RED))
	data.add_section(affixes)
	var upgrades := InfoSection.create("Mögliche Upgrades", true)
	upgrades.add(InfoLine.create("Normal", InfoLine.Tone.SUBHEADING))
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
	assert_eq(
		panel.get_section_headings(),
		["Regeln", "Elite-Gegner", "Mögliche Upgrades"] as Array[String]
	)
	assert_eq(
		panel.get_line_texts("Regeln"),
		["Überlebe 5:00 Minuten", "Lebensraub halbiert", "Mehr Tempo"] as Array[String]
	)


func test_the_panel_is_as_wide_as_the_config_says() -> void:
	var panel := _build_panel()

	assert_eq(panel.custom_minimum_size.x, float(_texts.panel_width_px))


func test_a_disadvantage_is_muted_orange_and_an_improvement_green_not_only_by_color() -> void:
	var panel := _build_panel()
	var rules_box := panel.get_node("%Sections").get_child(0)
	var rows := (rules_box.get_meta(&"lines") as VBoxContainer).get_children()

	var worse := rows[1].get_node("Text") as Label
	var better := rows[2].get_node("Text") as Label
	assert_eq(worse.get_theme_color(&"font_color"), _texts.worse_color)
	assert_eq(better.get_theme_color(&"font_color"), _texts.better_color)
	assert_ne(worse.text, "", "der Text steht immer da, die Farbe ist nur Zusatz")


func test_an_affix_has_a_colored_dot_before_its_text() -> void:
	var panel := _build_panel()
	var affix_box := panel.get_node("%Sections").get_child(1)
	var row := (affix_box.get_meta(&"lines") as VBoxContainer).get_child(0)

	var swatch := row.get_child(0) as ColorRect
	assert_eq(swatch.color, Color.RED)
	assert_eq(swatch.custom_minimum_size, Vector2.ONE * _texts.swatch_size_px)


func test_the_list_of_upgrades_starts_collapsed_and_the_button_toggles_it() -> void:
	var panel := _build_panel()
	var toggle := panel.find_toggle_button("Mögliche Upgrades")

	assert_false(panel.is_section_expanded("Mögliche Upgrades"))
	assert_eq(toggle.text, "Mögliche Upgrades anzeigen")

	toggle.pressed.emit()
	assert_true(panel.is_section_expanded("Mögliche Upgrades"))
	assert_eq(toggle.text, "Mögliche Upgrades verbergen")

	toggle.pressed.emit()
	assert_false(panel.is_section_expanded("Mögliche Upgrades"))


func test_a_normal_section_has_no_toggle_button() -> void:
	assert_null(_build_panel().find_toggle_button("Regeln"))


func test_showing_again_replaces_the_sections() -> void:
	var panel := _build_panel()
	var other := DungeonInfoData.new()
	other.title = "Turm · Stufe 1"
	var only := InfoSection.create("Regeln")
	only.add(InfoLine.create("Besiege den Boss"))
	other.add_section(only)

	panel.show_info(other)
	await get_tree().process_frame

	assert_eq(panel.get_section_headings(), ["Regeln"] as Array[String])


func test_the_popup_shows_the_box_and_the_close_button_hides_it() -> void:
	var popup := add_child_autofree(PopupScene.instantiate()) as DungeonInfoPopup

	popup.show_info(_data())

	assert_true(popup.visible)
	assert_eq(popup.get_panel().get_section_headings().size(), 3)
	assert_eq(popup.get_close_button().text, "Schließen")
	assert_gte(popup.get_close_button().custom_minimum_size.y, 44.0)
	popup.get_close_button().pressed.emit()
	assert_false(popup.visible)
