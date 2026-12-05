extends UiStateTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): Das Runen-Fenster nennt die Runenwörter
# des Stabs mit Namen und Stufe, meldet ein neu entdecktes Wort und hat einen Knopf, der eine
# Runentafel liest (nur mit Tafel im Besitz).
# Etappe 15 (6.4): Der Name steht in der Farbe des Worts (mindestens 4,5 : 1 Kontrast), eine Linie
# verbindet seine Plätze, das erste Bilden spielt einen Effekt (nur in einem sichtbaren Fenster),
# der Hinweis verschwindet nach `word_note_visible_s`, der Knopf der Tafel trägt ihre Farbe und ist
# auch ohne Stab zu sehen.

const PanelScene = preload("res://src/features/runes/rune_panel.tscn")
const STAFF: String = "staff-1"


func _character(materials: Dictionary[String, int], supports: Array[StringName] = []) -> SaveData:
	var staff_entry := GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)
	var holdings := SaveFixture.holdings_with(
		materials, game_content, ItemHoldings.create([staff_entry] as Array[GridItemEntry], [])
	)
	var rune_set := StaffRuneSet.create(&"fireball")
	for slot_index in supports.size():
		rune_set = rune_set.with_support(slot_index, SocketedRune.create(supports[slot_index], 1))
	var save_data := SaveData.create_new(game_content).with_holdings(holdings)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(
			StaffRunes.create({STAFF: rune_set} as Dictionary[String, StaffRuneSet])
		)
	)


func _build_panel() -> RunePanel:
	var panel := PanelScene.instantiate() as RunePanel
	add_child_autofree(panel)
	panel.show_staff(STAFF)
	return panel


func _tablet_id() -> String:
	return game_content.runes.words.tablet.item_id


func test_a_staff_without_a_word_shows_no_word_line_and_no_tablet_button() -> void:
	start_game_with(_character({}))

	var panel := _build_panel()

	assert_eq(panel.get_word_box().get_words_text(), "")
	assert_false(panel.get_word_box().get_tablet_button().visible)


func test_socketing_a_word_names_it_and_reports_the_discovery() -> void:
	start_game_with(
		_character(
			{"rune_rapid_fire_1": 1} as Dictionary[String, int],
			[&"multi_projectile"] as Array[StringName]
		)
	)
	var panel := _build_panel()

	assert_true(GameState.insert_rune(STAFF, "rune_rapid_fire_1", 1).is_ok)

	var word := game_content.runes.words.get_word(&"barrage")
	assert_string_contains(panel.get_word_box().get_words_text(), word.display_name)
	assert_string_contains(panel.get_word_box().get_words_text(), "Stufe 1")
	assert_string_contains(panel.get_word_box().get_note_text(), word.display_name)


func test_the_tablet_button_reads_a_tablet_and_names_the_word_with_its_runes() -> void:
	start_game_with(_character({_tablet_id(): 1} as Dictionary[String, int]))
	var panel := _build_panel()
	var button := panel.get_word_box().get_tablet_button()
	assert_true(button.visible)
	assert_string_contains(button.text, "1")
	assert_gte(button.get_combined_minimum_size().y, 44.0, "groß genug zum Treffen")

	button.pressed.emit()

	assert_eq(GameState.get_known_rune_word_ids().size(), 1)
	var word := game_content.runes.words.get_word(
		StringName(GameState.get_known_rune_word_ids()[0])
	)
	assert_string_contains(panel.get_word_box().get_note_text(), word.display_name)
	assert_string_contains(
		panel.get_word_box().get_note_text(),
		game_content.runes.get_support_rune(word.rune_ids[0]).display_name
	)
	assert_false(button.visible, "keine Tafel mehr")


func _form_barrage() -> RunePanel:
	start_game_with(
		_character(
			{"rune_rapid_fire_1": 1} as Dictionary[String, int],
			[&"multi_projectile"] as Array[StringName]
		)
	)
	var panel := _build_panel()
	assert_true(GameState.insert_rune(STAFF, "rune_rapid_fire_1", 1).is_ok)
	return panel


func test_the_word_name_is_drawn_in_a_readable_version_of_its_color() -> void:
	var panel := _form_barrage()
	var ui := game_content.runes.ui
	var word := game_content.runes.words.get_word(&"barrage")

	var labels := panel.get_word_box().get_word_labels()
	assert_eq(labels.size(), 1)
	var expected := ColorContrast.readable(
		word.accent_color, ui.text_background_color, ui.min_text_contrast
	)
	assert_eq(labels[0].get_theme_color(&"font_color"), expected)
	for any_word in game_content.runes.words.words:
		var shown := ColorContrast.readable(
			any_word.accent_color, ui.text_background_color, ui.min_text_contrast
		)
		assert_gte(ColorContrast.ratio(shown, ui.text_background_color), 4.5, any_word.display_name)


func test_a_line_links_the_slots_of_the_word() -> void:
	var panel := _form_barrage()

	var linked := panel.get_word_box().get_linked_slots()
	assert_eq(linked.size(), 1)
	assert_eq(linked[0], [0, 1] as Array[int])
	assert_eq(
		panel.get_word_box().get_link_colors()[0],
		game_content.runes.words.get_word(&"barrage").accent_color
	)


func test_the_reverse_order_links_nothing() -> void:
	start_game_with(
		_character(
			{"rune_multi_projectile_1": 1} as Dictionary[String, int],
			[&"rapid_fire"] as Array[StringName]
		)
	)
	var panel := _build_panel()
	assert_true(GameState.insert_rune(STAFF, "rune_multi_projectile_1", 1).is_ok)

	assert_eq(panel.get_word_box().get_linked_slots().size(), 0)
	assert_eq(panel.get_word_box().get_burst_count(), 0)


func test_the_first_forming_plays_the_discovery_effect_in_a_visible_panel() -> void:
	var panel := _form_barrage()

	assert_eq(panel.get_word_box().get_burst_count(), 1)
	assert_true(panel.get_word_box().is_pulsing())


func test_a_hidden_panel_shows_the_note_but_plays_no_effect() -> void:
	start_game_with(
		_character(
			{"rune_rapid_fire_1": 1} as Dictionary[String, int],
			[&"multi_projectile"] as Array[StringName]
		)
	)
	var panel := _build_panel()
	panel.visible = false

	assert_true(GameState.insert_rune(STAFF, "rune_rapid_fire_1", 1).is_ok)

	assert_ne(panel.get_word_box().get_note_text(), "")
	assert_eq(panel.get_word_box().get_burst_count(), 0)


func test_the_note_disappears_after_its_time() -> void:
	var panel := _form_barrage()
	var timer := panel.get_word_box().get_note_timer()

	assert_false(timer.is_stopped())
	assert_almost_eq(timer.wait_time, game_content.runes.ui.word_note_visible_s, 0.001)
	timer.timeout.emit()
	assert_eq(panel.get_word_box().get_note_text(), "")


func test_the_tablet_button_wears_the_tablet_color() -> void:
	start_game_with(_character({_tablet_id(): 2} as Dictionary[String, int]))
	var panel := _build_panel()
	var button := panel.get_word_box().get_tablet_button()

	assert_eq(button.get_theme_color(&"font_color"), game_content.runes.words.tablet.accent_color)


func test_the_tablet_button_is_reachable_without_a_staff() -> void:
	var save_data := SaveData.create_new(game_content).with_holdings(
		SaveFixture.holdings_with(
			{_tablet_id(): 1} as Dictionary[String, int],
			game_content,
			ItemHoldings.create([] as Array[GridItemEntry], [])
		)
	)
	start_game_with(save_data)
	var panel := _build_panel()

	assert_true(panel.is_no_staff_hint_visible())
	assert_true(panel.get_word_box().get_tablet_button().is_visible_in_tree())
