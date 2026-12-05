extends UiStateTestCase

# Neu (PRD GUI-Untermenüs P1, Nachbesserung): Ein Klick auf einen Runenplatz öffnet das Fenster
# „Rune wählen“. Es zeigt nur die Runen, die in diesen Platz passen, mit Stufe, Anzahl und Wirkung.
# Ein Klick setzt die Rune ein (oder tauscht sie gegen die, die dort steckt) und schließt das
# Fenster; „Herausnehmen“ leert den Platz. Geht etwas nicht, bleibt das Fenster offen und sagt,
# warum. Verschmelzen geht in der Zeile der Rune.
#
# Erwartete Werte: Eisenstab der Salve mit Feuerball und 2 Plätzen für Unterstützungs-Runen;
# Texte aus der `RuneUiConfig`.

const PanelScene = preload("res://src/features/runes/rune_panel.tscn")
const STAFF: String = "staff-1"


func _character(
	runes: Dictionary[String, int],
	supports: Dictionary[int, SocketedRune] = {},
	skill_id: StringName = &"fireball"
) -> SaveData:
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)]
	var holdings := SaveFixture.holdings_with(runes, game_content, ItemHoldings.create(active, []))
	var save_data := SaveData.create_new(game_content).with_holdings(holdings)
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(skill_id, supports)
	}
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)


func _build_panel() -> RunePanel:
	var panel := PanelScene.instantiate() as RunePanel
	add_child_autofree(panel)
	panel.show_staff(STAFF)
	return panel


## Öffnet das Fenster über den Platz (Unterstützung ab 0, sonst `RuneSocketing.SKILL_SLOT`).
func _open(panel: RunePanel, slot_index: int) -> RunePicker:
	var slot := panel.get_skill_slot()
	if slot_index != RuneSocketing.SKILL_SLOT:
		slot = panel.get_support_slots()[slot_index]
	slot.pressed.emit()
	return panel.get_picker()


func test_a_corrupted_piece_has_its_own_row_and_goes_in_as_that_piece() -> void:
	# Neu (PRD Barriere/Schwarzglut/Verderben 6.6, Etappe 6): Eine verderbte Rune (hier überladen
	# auf Stufe 4, mit Bonus) steht als eigene Zeile mit dem Bonus im Namen, ohne Verschmelzen, und
	# nicht im Platz der Fertigkeits-Rune. Ein Klick setzt genau dieses Stück ein.
	var piece_name := "Verderbte Rune: Durchbohren (Stufe 4) – Entfesselt"
	start_game_with(
		SaveFixture.with_corrupted_piece(
			_character({"rune_pierce_2": 1}), &"pierce", 4, game_content, &"unleashed"
		)
	)
	var panel := _build_panel()
	var picker := _open(panel, 0)

	var unleashed := game_content.runes.corruption.get_bonus(&"unleashed")
	var effect := RuneTexts.describe_level(
		game_content.runes.get_support_rune(&"pierce"), 4, _ui(), unleashed
	)
	var texts := picker.get_list_texts()
	assert_eq(texts.size(), 2)
	assert_string_contains(texts[1], piece_name)
	assert_string_contains(texts[1], effect)
	assert_false(texts[1].contains("Preis: −"), "entfesselt: kein Preis")
	assert_string_contains(picker.get_list_rows()[1].tooltip_text, unleashed.describe())
	assert_null(picker.get_merge_button("corrupted_rune_pierce_4"))

	picker.get_list_rows()[1].pressed.emit()

	assert_false(picker.is_open())
	var socketed := GameState.get_staff_runes().get_set(STAFF).get_support(0)
	assert_eq(socketed.instance_id, "corrupted-rune-0")
	var slot := panel.get_support_slots()[0]
	assert_eq(slot.get_rune_item_id(), "corrupted_rune_pierce_4")
	assert_string_contains(slot.tooltip_text, piece_name)
	assert_string_contains(slot.tooltip_text, effect)
	assert_string_contains(slot.tooltip_text, "Entfesselt: " + unleashed.describe())
	assert_eq(_open(panel, 0).get_current_text(), piece_name)
	picker.close()
	for row_text in _open(panel, RuneSocketing.SKILL_SLOT).get_list_texts():
		assert_false(row_text.contains("Verderbte"), row_text)


func _ui() -> RuneUiConfig:
	return game_content.runes.ui


func _support_effect(rune_id: StringName, level: int) -> String:
	return RuneTexts.describe_level(game_content.runes.get_support_rune(rune_id), level, _ui())


func test_a_click_on_a_free_support_slot_opens_the_picker_for_support_runes() -> void:
	start_game_with(_character({"rune_pierce_2": 3, "rune_burst_1": 1, "skill_rune_fireball": 1}))
	var panel := _build_panel()

	var picker := _open(panel, 1)

	assert_true(picker.is_open())
	assert_eq(picker.get_title_text(), "Unterstützungs-Rune wählen")
	assert_eq(picker.get_current_text(), "", "der Platz ist frei")
	assert_false(picker.get_remove_button().visible)
	assert_eq(
		picker.get_list_texts(),
		(
			[
				"Durchbohren (Stufe 2) ×3\n" + _support_effect(&"pierce", 2),
				"Glutbersten (Stufe 1) ×1\n" + _support_effect(&"burst", 1),
			]
			as Array[String]
		),
		"nur Unterstützungs-Runen, keine Filterknöpfe nötig"
	)


func test_the_skill_slot_shows_only_skill_runes() -> void:
	start_game_with(_character({"rune_pierce_2": 1, "skill_rune_fireball": 1}))
	var panel := _build_panel()

	var picker := _open(panel, RuneSocketing.SKILL_SLOT)

	assert_eq(picker.get_title_text(), "Fertigkeits-Rune wählen")
	var fireball := game_content.runes.get_item("skill_rune_fireball")
	assert_eq(
		picker.get_list_texts(),
		["Fertigkeits-Rune Feuerball ×1\n" + fireball.skill_rune.description] as Array[String]
	)


func test_a_click_on_a_rune_puts_it_into_that_slot_and_closes() -> void:
	start_game_with(_character({"rune_pierce_2": 2}))
	var panel := _build_panel()
	var picker := _open(panel, 1)

	picker.get_list_rows()[0].pressed.emit()

	assert_false(picker.is_open())
	assert_eq(panel.get_support_slots()[1].get_rune_item_id(), "rune_pierce_2")
	assert_eq(panel.get_support_slots()[0].get_rune_item_id(), "", "genau dieser Platz")
	assert_string_contains(panel.get_summary_text(), "durchschlägt 2 Gegner")


func test_a_filled_slot_shows_its_rune_and_can_be_emptied() -> void:
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"pierce", 2)}
	start_game_with(_character({}, supports))
	var panel := _build_panel()
	var picker := _open(panel, 0)

	assert_eq(picker.get_current_text(), "Durchbohren (Stufe 2)")
	assert_true(picker.get_remove_button().visible)
	assert_eq(picker.get_remove_button().text, "Herausnehmen")

	picker.get_remove_button().pressed.emit()

	assert_false(picker.is_open())
	assert_eq(panel.get_support_slots()[0].get_rune_item_id(), "")
	assert_eq(GameState.save_data.holdings.count_of("rune_pierce_2"), 1, "zurück im Lager")


func test_a_click_on_another_rune_swaps_it_in_one_step() -> void:
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"pierce", 2)}
	start_game_with(_character({"rune_burst_1": 1}, supports))
	var panel := _build_panel()
	var picker := _open(panel, 0)

	picker.get_list_rows()[0].pressed.emit()

	assert_eq(panel.get_support_slots()[0].get_rune_item_id(), "rune_burst_1")
	assert_eq(GameState.save_data.holdings.count_of("rune_pierce_2"), 1)


func test_a_rune_that_cannot_go_in_keeps_the_picker_open_and_says_why() -> void:
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"pierce", 1)}
	start_game_with(_character({"rune_pierce_3": 1}, supports))
	var panel := _build_panel()
	var picker := _open(panel, 1)

	picker.get_list_rows()[0].pressed.emit()

	assert_true(picker.is_open())
	assert_eq(
		picker.get_feedback_text(), "Dieselbe Unterstützungs-Rune passt nur einmal in einen Stab."
	)


func test_without_fitting_runes_the_picker_says_where_they_come_from() -> void:
	start_game_with(_character({"skill_rune_fireball": 1}))
	var panel := _build_panel()

	var picker := _open(panel, 0)

	assert_true(picker.get_list_texts().is_empty())
	assert_true(picker.is_empty_hint_visible())
	assert_eq(picker.get_empty_hint_text(), _ui().empty_list_text)


func test_without_a_spare_skill_rune_the_picker_explains_the_skill_slot() -> void:
	start_game_with(_character({"rune_pierce_1": 1}))
	var panel := _build_panel()

	var picker := _open(panel, RuneSocketing.SKILL_SLOT)

	assert_true(picker.is_empty_hint_visible())
	assert_eq(picker.get_empty_hint_text(), _ui().empty_skill_list_text)


func test_three_equal_runes_can_be_merged_in_the_picker() -> void:
	start_game_with(_character({"rune_pierce_1": 3, "rune_burst_1": 2, "ingot_copper": 1}))
	var panel := _build_panel()
	var picker := _open(panel, 0)

	assert_null(picker.get_merge_button("rune_burst_1"), "zwei reichen nicht")
	var button := picker.get_merge_button("rune_pierce_1")
	assert_false(button.disabled)
	assert_eq(
		button.tooltip_text,
		"3 gleiche Runen werden eine der Stufe 2. Kostet 1 × Kupferbarren, gibt 10 Juwelier-EP."
	)

	button.pressed.emit()

	assert_true(picker.is_open(), "Verschmelzen schließt das Fenster nicht")
	assert_string_starts_with(picker.get_list_texts()[0], "Durchbohren (Stufe 2) ×1")


func test_the_merge_button_says_what_is_missing() -> void:
	start_game_with(_character({"rune_pierce_1": 3}))
	var panel := _build_panel()
	var picker := _open(panel, 0)

	var button := picker.get_merge_button("rune_pierce_1")

	assert_true(button.disabled)
	assert_eq(button.tooltip_text, "Zum Verschmelzen fehlt: 1 × Kupferbarren.")


func test_the_keyboard_starts_on_the_first_rune_and_returns_to_the_slot() -> void:
	start_game_with(_character({"rune_pierce_2": 1}))
	var panel := _build_panel()
	var picker := _open(panel, 1)

	assert_true(picker.get_list_rows()[0].has_focus(), "Pfeiltasten und Enter gehen sofort")

	picker.close()

	assert_true(panel.get_support_slots()[1].has_focus(), "zurück auf den Platz")


func test_every_row_is_big_enough_to_hit() -> void:
	start_game_with(_character({"rune_pierce_2": 1}))
	var panel := _build_panel()
	var picker := _open(panel, 0)

	assert_gte(picker.get_list_rows()[0].custom_minimum_size.y, 44.0)


func test_the_picker_has_an_encyclopedia_button() -> void:
	start_game_with(_character({}))
	var panel := _build_panel()
	var picker := _open(panel, 0)

	var buttons := picker.find_children("*", "EncyclopediaButton", true, false)
	assert_eq(buttons.size(), 1)
	assert_eq((buttons[0] as EncyclopediaButton).page, InfoSection.Category.RUNES)


# PRD Kettenblitz/Pulsschlag 4.4, Etappe 5: Mit dem Kettenblitz im Stab steht eine Projektil-Rune
# abgeblendet in der Liste, mit dem Grund in der Zeile; eine passende Rune bleibt, wie sie ist.
func test_a_rune_that_does_not_work_with_the_skill_is_dimmed_and_says_why() -> void:
	start_game_with(
		_character(
			{"rune_pierce_1": 1, "rune_heavy_ember_1": 1},
			{} as Dictionary[int, SocketedRune],
			&"chain_lightning"
		)
	)
	var panel := _build_panel()

	var picker := _open(panel, 0)

	var texts := picker.get_list_texts()
	var rows := picker.get_list_rows()
	var pierce_index := 0 if texts[0].begins_with("Durchbohren") else 1
	assert_string_ends_with(
		texts[pierce_index], "\nWirkt nicht mit Kettenblitz (braucht Projektil)"
	)
	assert_false(rows[pierce_index].is_fitting())
	assert_true(rows[1 - pierce_index].is_fitting())
	assert_false(texts[1 - pierce_index].contains("Wirkt nicht"))
