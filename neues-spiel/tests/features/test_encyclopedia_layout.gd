extends UiStateTestCase

# Neu (PRD GUI-Untermenüs P16): Ein Kapitel mit nur einer Seite hat keine Reiterzeile (ein einzelner
# Reiter ist kein Reiter), auch nach Suche und Neuladen; die Steuerung steht als Tabelle mit Tasten
# als Plaketten; die Suche hat Rahmen und Lupe wie im Passivbaum.

const ScreenScene = preload("res://src/features/encyclopedia/encyclopedia_screen.tscn")


func _build_screen() -> EncyclopediaScreen:
	start_game_with(SaveData.create_new(game_content))
	return add_child_autofree(ScreenScene.instantiate()) as EncyclopediaScreen


func _page_tabs(screen: EncyclopediaScreen) -> Control:
	return screen.get_node("%PageTabs") as Control


func _search(screen: EncyclopediaScreen, query: String) -> void:
	var edit := screen.get_node("%SearchEdit") as LineEdit
	edit.text = query
	edit.text_changed.emit(query)


func _chapter_index(screen: EncyclopediaScreen, category: InfoSection.Category) -> int:
	return screen.config.chapters.find(screen.config.find_chapter(category))


func test_a_chapter_with_one_page_has_no_tab_row() -> void:
	var screen := _build_screen()

	assert_eq(screen.get_page_titles().size(), 1, "Erste Schritte hat eine Seite")
	assert_false(_page_tabs(screen).visible)
	assert_true((screen.get_node("%Scroll") as Control).visible)


func test_the_tab_row_stays_hidden_after_a_refresh_and_a_cleared_search() -> void:
	var screen := _build_screen()

	screen.refresh()
	assert_false(_page_tabs(screen).visible, "nach refresh")
	_search(screen, "Blink")
	_search(screen, "")
	assert_false(_page_tabs(screen).visible, "nach geleerter Suche")


func test_a_chapter_with_several_pages_keeps_its_tab_row() -> void:
	var screen := _build_screen()

	screen.select_chapter(_chapter_index(screen, InfoSection.Category.SMELTING))
	assert_gt(screen.get_page_titles().size(), 1)
	assert_true(_page_tabs(screen).visible)
	_search(screen, "Blink")
	assert_false(_page_tabs(screen).visible, "während der Suche")
	_search(screen, "")
	assert_true(_page_tabs(screen).visible, "nach geleerter Suche")


func test_open_page_of_a_single_page_chapter_hides_the_tab_row() -> void:
	var screen := _build_screen()
	screen.select_chapter(_chapter_index(screen, InfoSection.Category.SMELTING))

	screen.open_page(InfoSection.Category.FIRST_STEPS)

	assert_false(_page_tabs(screen).visible)


func test_the_controls_stand_as_key_plaques_beside_their_effect() -> void:
	var screen := _build_screen()
	await wait_physics_frames(2)
	var box := screen.get_info_panel().find_section_box(screen.config.info.controls_heading)
	assert_not_null(box)

	var key_cells: Array[Control] = []
	for row in (box.get_meta(&"lines") as VBoxContainer).get_children():
		var cell := row.get_node_or_null("Key") as Control
		if cell != null:
			key_cells.append(cell)
	assert_eq(key_cells.size(), screen.config.info.controls.size(), "eine Plakette je Taste")
	var esc_found := false
	for cell in key_cells:
		var cap := cell.get_child(0) as Label
		assert_eq(cap.theme_type_variation, &"KeyCapLabel")
		esc_found = esc_found or cap.text == "Esc"
		var text_label := cell.get_parent().get_node("Text") as Control
		var first_text := key_cells[0].get_parent().get_node("Text") as Control
		assert_almost_eq(text_label.global_position.x, first_text.global_position.x, 0.5, cap.text)
	assert_true(esc_found, "Esc steht als Plakette da")


func test_a_search_for_a_key_finds_the_controls() -> void:
	var screen := _build_screen()

	_search(screen, "Leertaste")

	var texts := PackedStringArray()
	for button in screen.get_result_buttons():
		texts.append(button.text)
	assert_string_contains("\n".join(texts), "Leertaste: Blink")


func test_the_search_field_has_a_frame_and_a_magnifier() -> void:
	var screen := _build_screen()
	var edit := screen.get_node("%SearchEdit") as LineEdit

	assert_eq(edit.theme_type_variation, &"SearchLineEdit")
	assert_not_null(screen.config.search_icon)
	assert_eq(edit.right_icon, screen.config.search_icon)
