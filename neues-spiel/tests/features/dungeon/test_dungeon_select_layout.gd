extends UiStateTestCase

# Neu (PRD GUI-Untermenüs P14, Dungeon-Auswahl 4.3): Die Seite hat eine Kopfzeile mit Titel links
# und Enzyklopädie-Knopf rechts (G11). Eine gesperrte Kachel ist an der Fläche erkennbar (dunklere
# Kachel, abgeblendetes Bild) und am Schloss vor dem Grund; der Grund steht in normaler Textfarbe
# mit Kontrast ≥ 4,5 : 1, die Kachel selbst ist nicht durchsichtig. Alle Kacheln sind gleich hoch,
# und „Noch keine Stufe geschafft“ (zwei Zeilen) macht eine Kachel nicht höher als
# „Höchste Stufe: 1“.
# Tastatur: Jede Kachel ist per Tab erreichbar, Enter öffnet das Detail, eine gesperrte nicht.

const PanelScene = preload("res://src/features/dungeon/panel/dungeon_panel.tscn")

var _panel: DungeonPanel


func _build_panel() -> DungeonPanel:
	start_game_with(SaveData.create_new(game_content))
	_panel = PanelScene.instantiate() as DungeonPanel
	_panel.size = Vector2(1270, 800)
	add_child_autofree(_panel)
	await wait_process_frames(3)
	return _panel


## Die erste gesperrte Kachel, ohne Maus darüber (im Testlauf meldet Godot die Maus beliebig).
func _locked_tile() -> PortraitTile:
	for tile in _panel.get_tiles():
		if tile.is_locked:
			tile.mouse_exited.emit()
			return tile
	return null


func _record_label(tile: PortraitTile) -> Label:
	return tile.get_node("%RecordLabel") as Label


func test_the_page_has_a_head_with_the_title_left_and_the_encyclopedia_right() -> void:
	await _build_panel()

	var head := _panel.get_node("%Head") as HBoxContainer
	var title := _panel.get_node("%TitleLabel") as Label
	var button := _panel.get_node("%EncyclopediaButton") as EncyclopediaButton
	assert_eq(head.get_index(), 0, "Kopfzeile oben")
	assert_eq(title.get_parent(), head)
	assert_eq(button.get_parent(), head)
	assert_lt(title.get_index(), button.get_index(), "Titel links, Knopf rechts")
	assert_eq(title.text, _panel.ui_config.panel_title)
	assert_eq(button.page, InfoSection.Category.OVERVIEW, "Kapitel Dungeons")
	assert_eq((_panel.get_node("%Panel") as TitledPanel).title, "", "Titel nicht doppelt")


func test_a_locked_tile_names_its_reason_with_a_lock_in_normal_text() -> void:
	await _build_panel()

	var tile := _locked_tile()
	var label := _record_label(tile)

	assert_not_null(tile, "neuer Spielstand: Friedhof gesperrt")
	assert_true(tile.get_record_text().begins_with(_panel.ui_config.tile_lock_symbol))
	assert_string_contains(tile.get_record_text(), "Warlock")
	assert_eq(label.theme_type_variation, &"", "normale Textfarbe statt DimLabel")
	assert_eq(tile.modulate, Color.WHITE, "Text nicht blass")


func test_a_locked_tile_has_a_darker_surface_and_a_dimmed_picture() -> void:
	await _build_panel()

	var tile := _locked_tile()
	var free_tile := _panel.get_tiles()[0]
	free_tile.mouse_exited.emit()

	assert_eq(tile.theme_type_variation, &"TileLocked")
	var locked_bg := (tile.get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color
	var free_bg := (free_tile.get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color
	assert_lt(locked_bg.get_luminance(), free_bg.get_luminance(), "Fläche dunkler")
	assert_eq(
		(tile.get_node("%PortraitArea") as Control).modulate, _panel.ui_config.locked_modulate
	)
	assert_eq((free_tile.get_node("%PortraitArea") as Control).modulate, Color.WHITE)


func test_the_lock_reason_keeps_its_contrast_also_with_focus() -> void:
	await _build_panel()
	var tile := _locked_tile()
	var label := _record_label(tile)

	for is_focused: bool in [false, true]:
		if is_focused:
			tile.focus_entered.emit()
		var background := (tile.get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color
		var text_color := label.get_theme_color(&"font_color") * tile.modulate * label.modulate
		assert_true(
			_contrast(text_color, background) >= 4.5,
			"Fokus %s: %.2f" % [is_focused, _contrast(text_color, background)]
		)


func test_all_tiles_are_equally_high() -> void:
	await _build_panel()

	var tiles := _panel.get_tiles()
	assert_gt(tiles.size(), 1)
	for tile in tiles:
		assert_almost_eq(tile.size.y, tiles[0].size.y, 0.5, tile.get_name_text())


func test_a_two_line_progress_text_does_not_make_the_tile_higher() -> void:
	await _build_panel()
	var height_without_progress := _panel.get_tiles()[0].get_combined_minimum_size().y

	GameState.record_dungeon_result(game_content.dungeon.get_first_dungeon(), 1, true)
	await wait_process_frames(3)

	var tile := _panel.get_tiles()[0]
	assert_eq(tile.get_record_text(), "Höchste Stufe: 1")
	assert_almost_eq(tile.get_combined_minimum_size().y, height_without_progress, 0.5)


func test_tab_reaches_every_tile_and_enter_opens_only_a_free_one() -> void:
	await _build_panel()
	var tiles := _panel.get_tiles()
	tiles[0].grab_focus()

	for index in range(1, tiles.size()):
		assert_eq(
			tiles[index - 1].find_next_valid_focus(), tiles[index], "Tab zur Kachel %d" % index
		)

	_locked_tile()._gui_input(_accept())
	assert_false(_panel.get_detail_window().is_open(), "gesperrt öffnet nichts")
	tiles[0]._gui_input(_accept())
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
