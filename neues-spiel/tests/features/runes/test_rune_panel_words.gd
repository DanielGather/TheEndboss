extends UiStateTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): Das Runen-Fenster nennt die Runenwörter
# des Stabs mit Namen und Stufe, meldet ein neu entdecktes Wort und hat einen Knopf, der eine
# Runentafel liest (nur mit Tafel im Besitz). Die eigene Optik folgt in Etappe 15.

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

	assert_eq(panel.get_rune_words_text(), "")
	assert_false(panel.get_tablet_button().visible)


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
	assert_string_contains(panel.get_rune_words_text(), word.display_name)
	assert_string_contains(panel.get_rune_words_text(), "Stufe 1")
	assert_string_contains(panel.get_note_text(), word.display_name)


func test_the_tablet_button_reads_a_tablet_and_names_the_word_with_its_runes() -> void:
	start_game_with(_character({_tablet_id(): 1} as Dictionary[String, int]))
	var panel := _build_panel()
	var button := panel.get_tablet_button()
	assert_true(button.visible)
	assert_string_contains(button.text, "1")
	assert_gte(button.get_combined_minimum_size().y, 44.0, "groß genug zum Treffen")

	button.pressed.emit()

	assert_eq(GameState.get_known_rune_word_ids().size(), 1)
	var word := game_content.runes.words.get_word(
		StringName(GameState.get_known_rune_word_ids()[0])
	)
	assert_string_contains(panel.get_note_text(), word.display_name)
	assert_string_contains(
		panel.get_note_text(), game_content.runes.get_support_rune(word.rune_ids[0]).display_name
	)
	assert_false(button.visible, "keine Tafel mehr")
