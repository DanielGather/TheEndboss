extends UiStateTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 5.1 und 5.5, Etappe 9): Im Runen-Fenster eines Boss-Stabs
# stehen unter den Plätzen der Bindungsplatz und der Auslöser-Platz, verbunden mit einem Pfeil.
# Fehlt die Auslöser-Rune, sagt das Fenster, dass der gebundene Zauber nichts tut. „Rune wählen“
# zeigt für den Bindungsplatz die Fertigkeits-Runen außer dem Hauptzauber, für den Auslöser-Platz
# nur Auslöser-Runen. Texte aus der `RuneUiConfig`.

const PanelScene = preload("res://src/features/runes/rune_panel.tscn")
const STAFF: String = "staff-1"


func _character(
	staff_item_id: String, runes: Dictionary[String, int], rune_set: StaffRuneSet = null
) -> SaveData:
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, staff_item_id, 0, 0, 0)]
	var holdings := SaveFixture.holdings_with(runes, game_content, ItemHoldings.create(active, []))
	var save_data := SaveData.create_new(game_content).with_holdings(holdings)
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: rune_set if rune_set != null else StaffRuneSet.create(&"fireball")
	}
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)


func _build_panel() -> RunePanel:
	var panel := PanelScene.instantiate() as RunePanel
	add_child_autofree(panel)
	panel.show_staff(STAFF)
	return panel


func _ui() -> RuneUiConfig:
	return game_content.runes.ui


func test_a_staff_without_bound_slots_shows_no_bound_row() -> void:
	start_game_with(_character("iron_staff_volley", {}))

	var panel := _build_panel()

	assert_false(panel.is_bound_row_visible())


func test_a_boss_staff_shows_bound_and_trigger_slot_with_captions() -> void:
	start_game_with(_character("warlock_staff", {}))

	var panel := _build_panel()

	assert_true(panel.is_bound_row_visible())
	assert_eq(panel.get_bound_slot().get_rune_item_id(), "")
	assert_eq(panel.get_trigger_slot().get_rune_item_id(), "")
	assert_eq(
		panel.get_bound_captions(), [_ui().bound_caption, _ui().trigger_caption] as Array[String]
	)
	assert_eq(
		panel.get_bound_slot().custom_minimum_size, panel.get_skill_slot().custom_minimum_size
	)


func test_a_bound_spell_without_trigger_is_explained() -> void:
	var rune_set := StaffRuneSet.create(&"fireball").with_bound_skill(&"pulse")
	start_game_with(_character("warlock_staff", {}, rune_set))

	var panel := _build_panel()

	assert_eq(panel.get_bound_slot().get_rune_item_id(), "skill_rune_pulse")
	assert_eq(
		panel.get_bound_hint_text(),
		_ui().bound_without_trigger_format.format({"spell": "Pulsschlag"})
	)


func test_a_complete_pair_names_spell_and_trigger() -> void:
	var rune_set := StaffRuneSet.create(&"fireball").with_bound_skill(&"pulse").with_trigger(
		&"trigger_crit", 2
	)
	start_game_with(_character("warlock_staff", {}, rune_set))

	var panel := _build_panel()

	assert_eq(panel.get_trigger_slot().get_rune_item_id(), "rune_trigger_crit_2")
	assert_eq(
		panel.get_bound_hint_text(),
		_ui().bound_ready_format.format({"spell": "Pulsschlag", "trigger": "Krit-Auslöser"})
	)


func test_the_picker_of_the_bound_slot_lists_skill_runes_but_not_the_main_spell() -> void:
	start_game_with(_character("warlock_staff", {"skill_rune_fireball": 1, "skill_rune_pulse": 1}))
	var panel := _build_panel()

	panel.get_bound_slot().pressed.emit()
	var picker := panel.get_picker()

	assert_true(picker.is_open())
	assert_eq(picker.get_slot_index(), RuneSocketing.BOUND_SLOT)
	assert_eq(picker.get_title_text(), _ui().picker_bound_title)
	var texts := picker.get_list_texts()
	assert_eq(texts.size(), 1)
	assert_string_starts_with(texts[0], "Fertigkeits-Rune Pulsschlag")

	picker.get_list_rows()[0].pressed.emit()

	assert_false(picker.is_open())
	assert_eq(GameState.get_staff_runes().get_set(STAFF).bound_skill_rune_id, &"pulse")


func test_the_picker_of_the_trigger_slot_lists_only_trigger_runes() -> void:
	start_game_with(
		_character(
			"warlock_staff", {"rune_trigger_kill_1": 2, "rune_pierce_1": 1, "skill_rune_pulse": 1}
		)
	)
	var panel := _build_panel()

	panel.get_trigger_slot().pressed.emit()
	var picker := panel.get_picker()

	assert_eq(picker.get_title_text(), _ui().picker_trigger_title)
	var texts := picker.get_list_texts()
	assert_eq(texts.size(), 1)
	assert_string_starts_with(texts[0], "Todes-Auslöser (Stufe 1) ×2")

	picker.get_list_rows()[0].pressed.emit()

	assert_eq(GameState.get_staff_runes().get_set(STAFF).trigger_rune_id, &"trigger_kill")
	assert_eq(panel.get_trigger_slot().get_rune_item_id(), "rune_trigger_kill_1")


# Etappe 11 (PRD 5.3): Drei gleiche Auslöser-Runen verschmelzen in ihrer Zeile wie
# Unterstützungs-Runen.
func test_three_equal_trigger_runes_can_be_merged_in_the_picker() -> void:
	start_game_with(_character("warlock_staff", {"rune_trigger_kill_1": 3, "ingot_copper": 1}))
	var panel := _build_panel()
	panel.get_trigger_slot().pressed.emit()
	var picker := panel.get_picker()

	var button := picker.get_merge_button("rune_trigger_kill_1")
	assert_not_null(button)
	assert_false(button.disabled)

	button.pressed.emit()

	assert_string_starts_with(picker.get_list_texts()[0], "Todes-Auslöser (Stufe 2) ×1")


func test_an_empty_trigger_list_says_where_trigger_runes_are_missing() -> void:
	start_game_with(_character("warlock_staff", {}))
	var panel := _build_panel()

	panel.get_trigger_slot().pressed.emit()

	assert_true(panel.get_picker().is_empty_hint_visible())
	assert_eq(panel.get_picker().get_empty_hint_text(), _ui().empty_trigger_list_text)


func test_removing_the_trigger_from_the_picker_empties_the_slot() -> void:
	var rune_set := StaffRuneSet.create(&"fireball").with_trigger(&"trigger_pain", 1)
	start_game_with(_character("warlock_staff", {}, rune_set))
	var panel := _build_panel()
	panel.get_trigger_slot().pressed.emit()

	assert_eq(panel.get_picker().get_current_text(), "Schmerz-Auslöser (Stufe 1)")
	panel.get_picker().get_remove_button().pressed.emit()

	assert_eq(GameState.get_staff_runes().get_set(STAFF).trigger_rune_id, &"")
	assert_eq(GameState.save_data.holdings.count_of("rune_trigger_pain_1"), 1)
