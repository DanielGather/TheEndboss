extends UiStateTestCase

# Neu (PRD GUI-Untermenüs P15, Boss-Auswahl 4.1): Die Seite hat wie die Dungeon-Auswahl (P14) eine
# Kopfzeile mit Titel links und Enzyklopädie-Knopf rechts (G11); der Knopf öffnet das Kapitel der
# Bosse. Jede Kachel hat eine dritte Zeile und eine Plakette: Der Archivar (ohne Stufen) zeigt statt
# Stufe und Bewertung „Ohne Stufen“ und eine neutrale Plakette, damit seine Kachel gleich hoch ist
# und bewusst anders wirkt statt leer. Alle Kacheln sind gleich hoch, auch wenn eine Bilanz mit
# Bestzeit zwei Zeilen braucht. Tastatur: Jede Kachel ist per Tab erreichbar, Enter öffnet das
# Detail.

const PanelScene = preload("res://src/features/boss_arena/boss_select_panel.tscn")
const EncyclopediaScene = preload("res://src/features/encyclopedia/encyclopedia_screen.tscn")

var _panel: BossSelectPanel


func _build_panel(save_data: SaveData = null) -> BossSelectPanel:
	start_game_with(save_data if save_data != null else SaveData.create_new(game_content))
	_panel = PanelScene.instantiate() as BossSelectPanel
	_panel.size = Vector2(1270, 800)
	add_child_autofree(_panel)
	await wait_process_frames(3)
	return _panel


func _archivist_tile() -> PortraitTile:
	for tile in _panel.get_tiles():
		if tile.get_name_text() == "Der Archivar":
			return tile
	return null


func test_the_page_has_a_head_with_the_title_left_and_the_encyclopedia_right() -> void:
	await _build_panel()

	var head := _panel.get_node("%Head") as HBoxContainer
	var title := _panel.get_node("%TitleLabel") as Label
	var button := _panel.get_node("%EncyclopediaButton") as EncyclopediaButton
	assert_eq(head.get_index(), 0, "Kopfzeile oben")
	assert_eq(title.get_parent(), head)
	assert_eq(button.get_parent(), head)
	assert_lt(title.get_index(), button.get_index(), "Titel links, Knopf rechts")
	assert_eq(title.text, _panel.ui_config.title)
	assert_eq((_panel.get_node("%Panel") as TitledPanel).title, "", "Titel nicht doppelt")


func test_the_encyclopedia_button_opens_the_chapter_of_the_bosses() -> void:
	await _build_panel()
	var button := _panel.get_node("%EncyclopediaButton") as EncyclopediaButton
	var screen := add_child_autofree(EncyclopediaScene.instantiate()) as EncyclopediaScreen

	screen.open_page(button.page, button.subject_id)

	var tabs := screen.get_node("%SubjectTabs") as UiTabs
	assert_eq(
		screen.get_subject_buttons()[tabs.get_selected()].text,
		_panel.get_tiles()[0].get_name_text(),
		"Kapitel Bosse, erster Boss der Seite"
	)


func test_every_tile_has_a_third_line_and_a_badge() -> void:
	await _build_panel()

	for tile in _panel.get_tiles():
		assert_false(tile.get_tier_text().is_empty(), tile.get_name_text())
		assert_true((tile.get_node("%TierLabel") as Label).visible, tile.get_name_text())
		assert_false(tile.get_rating_text().is_empty(), tile.get_name_text())
		assert_true((tile.get_node("%RatingBadge") as Control).visible, tile.get_name_text())


func test_the_archivist_shows_no_tiers_and_a_neutral_badge() -> void:
	await _build_panel()

	var tile := _archivist_tile()

	assert_not_null(tile)
	assert_eq(tile.get_tier_text(), _panel.ui_config.no_tiers_text)
	assert_eq(tile.get_rating_text(), _panel.ui_config.no_tiers_badge_text)
	assert_eq(tile.get_rating_color(), _panel.ui_config.no_tiers_badge_color)


func test_the_neutral_badge_is_readable_on_the_tile() -> void:
	await _build_panel()
	var tile := _archivist_tile()
	tile.mouse_exited.emit()

	var background := (tile.get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color
	var contrast := _contrast(_panel.ui_config.no_tiers_badge_color, background)
	assert_true(contrast >= 4.5, "%.2f" % contrast)


func test_all_tiles_need_the_same_height_also_with_a_best_time() -> void:
	var records: Dictionary[String, BossRecord] = {}
	records["warlock"] = BossRecord.create(12, 5, 225000, 1, "", 1)
	await _build_panel(SaveData.create_new(game_content).with_boss_records(records))

	var tiles := _panel.get_tiles()
	assert_string_contains(tiles[0].get_record_text(), "Bestzeit")
	for tile in tiles:
		assert_almost_eq(
			tile.get_combined_minimum_size().y,
			tiles[0].get_combined_minimum_size().y,
			0.5,
			tile.get_name_text()
		)
		assert_almost_eq(tile.size.y, tiles[0].size.y, 0.5, tile.get_name_text())


func test_tab_reaches_every_tile_and_enter_opens_the_detail() -> void:
	await _build_panel()
	var tiles := _panel.get_tiles()
	tiles[0].grab_focus()

	for index in range(1, tiles.size()):
		assert_eq(
			tiles[index - 1].find_next_valid_focus(), tiles[index], "Tab zur Kachel %d" % index
		)

	_archivist_tile()._gui_input(_accept())
	assert_true(_panel.get_detail_window().is_open(), "Enter öffnet das Detail")


func _accept() -> InputEventAction:
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true
	return accept


func _contrast(first: Color, second: Color) -> float:
	var first_luminance := first.srgb_to_linear().get_luminance()
	var second_luminance := second.srgb_to_linear().get_luminance()
	return (
		(maxf(first_luminance, second_luminance) + 0.05)
		/ (minf(first_luminance, second_luminance) + 0.05)
	)
