extends DamageReportTestCase

# Neu (PRD Damage-Meter A6, Etappe 6): Das Auswertungsfenster zeigt im Kopf Gesamtschaden,
# Gesamt-DPS, Laufzeit, Kills und Overkill, darunter Reiter: „Schaden“ (Tabelle der Quellen),
# „Karten“ und „Heilung“. Die Tabelle hat je Quelle eine Zeile mit allen Spalten des PRD, sortiert
# nach DPS; ein Klick auf eine Spaltenüberschrift sortiert danach, ein zweiter dreht die Richtung.
# Eine Quelle mit mehreren Teilen klappt per Klick auf; die Teile zeigen dieselben Spalten.


func _sample_tally() -> DamageMeterTally:
	var tally := new_tally()
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 2000.0)
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 4000.0, DamageMeterSource.PART_DIRECT, true)
	tick(tally, DamageMeterSource.OWNER_FIREBALL, 500.0)
	tick(tally, DamageMeterSource.OWNER_FIREBALL, 500.0)
	hit(
		tally,
		DamageMeterSource.OWNER_FIREWAVE,
		3000.0,
		DamageMeterSource.PART_DIRECT,
		false,
		500.0,
		true
	)
	hit(tally, DamageMeterSource.OWNER_ASH_CROWN, 1000.0)
	return tally


func test_the_head_shows_total_dps_time_kills_and_overkill() -> void:
	var window := open_window(_sample_tally(), 65000.0)

	assert_eq(
		window.get_head_texts(),
		["11 Tsd.", "169", "1:05", "1", "500"] as Array[String],
		"11.000 Schaden in 65 s"
	)
	assert_eq(window.get_head_captions()[0], "Gesamtschaden")


func test_rows_are_sorted_by_dps_with_all_columns() -> void:
	var window := open_window(_sample_tally())

	assert_eq(shown_names(window), ["Feuerball", "Feuerwelle", "Aschekrone"] as Array[String])
	var fireball := line_of(window, DamageMeterSource.OWNER_FIREBALL)
	assert_eq(
		fireball.get_cells(),
		(
			[
				"Feuerball",
				"7.000",
				"64 %",
				"700",
				"700",
				"0:10",
				"4",
				"50 %",
				"4.000",
				"4.000",
				"1.750",
				"0",
				"0",
			]
			as Array[String]
		)
	)
	var wave := line_of(window, DamageMeterSource.OWNER_FIREWAVE)
	assert_eq(wave.get_cell(DamageReportUiConfig.COLUMN_KILLS), "1")
	assert_eq(wave.get_cell(DamageReportUiConfig.COLUMN_OVERKILL), "500")
	assert_eq(wave.get_cell(DamageReportUiConfig.COLUMN_HIGHEST_CRIT), "–", "ohne Krit")


func test_the_dps_column_carries_the_sort_mark_by_default() -> void:
	var window := open_window(_sample_tally())
	var table := window.get_table()

	assert_eq(table.get_sort_column(), DamageReportUiConfig.COLUMN_DPS)
	assert_false(table.is_sorted_ascending())
	assert_eq(table.get_header_button(DamageReportUiConfig.COLUMN_DPS).text, "DPS ↓")
	assert_eq(table.get_header_button(DamageReportUiConfig.COLUMN_DAMAGE).text, "Schaden")


func test_a_click_on_a_header_sorts_and_a_second_click_turns_the_order() -> void:
	var tally := new_tally()
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0)
	hit(
		tally,
		DamageMeterSource.OWNER_PULSE,
		3000.0,
		DamageMeterSource.PART_DIRECT,
		false,
		0.0,
		true
	)
	hit(tally, DamageMeterSource.OWNER_PULSE, 0.0, DamageMeterSource.PART_DIRECT, false, 9.0, true)
	hit(tally, DamageMeterSource.OWNER_FIREWAVE, 2000.0)
	var window := open_window(tally)
	var kills_button := window.get_table().get_header_button(DamageReportUiConfig.COLUMN_KILLS)

	kills_button.pressed.emit()
	assert_eq(shown_names(window)[0], "Pulsschlag", "zwei Kills")
	assert_eq(kills_button.text, "Kills ↓")

	kills_button.pressed.emit()
	assert_eq(shown_names(window)[2], "Pulsschlag", "aufsteigend")
	assert_eq(kills_button.text, "Kills ↑")


func test_sorting_by_name_starts_alphabetically() -> void:
	var window := open_window(_sample_tally())

	window.get_table().get_header_button(DamageReportUiConfig.COLUMN_NAME).pressed.emit()

	assert_eq(shown_names(window), ["Aschekrone", "Feuerball", "Feuerwelle"] as Array[String])


func test_equal_values_keep_a_fixed_order() -> void:
	var tally := new_tally()
	for owner_id: StringName in [
		DamageMeterSource.OWNER_PULSE,
		DamageMeterSource.OWNER_FIREBALL,
		DamageMeterSource.OWNER_FIREWAVE,
	]:
		hit(tally, owner_id, 1000.0)
	var window := open_window(tally)
	var first := shown_names(window)

	window.get_table().get_header_button(DamageReportUiConfig.COLUMN_KILLS).pressed.emit()
	window.get_table().get_header_button(DamageReportUiConfig.COLUMN_DPS).pressed.emit()

	assert_eq(shown_names(window), first)


func test_a_row_with_several_parts_opens_with_the_same_columns() -> void:
	var window := open_window(_sample_tally())
	var fireball := line_of(window, DamageMeterSource.OWNER_FIREBALL)
	assert_true(fireball.can_expand())

	fireball.get_frame().pressed.emit()

	assert_eq(
		shown_names(window),
		["Feuerball", "  Direkttreffer", "  Brand", "Feuerwelle", "Aschekrone"] as Array[String]
	)
	var burn := window.get_table().get_lines()[2]
	assert_eq(burn.get_cell(DamageReportUiConfig.COLUMN_DAMAGE), "1.000")
	assert_eq(burn.get_cell(DamageReportUiConfig.COLUMN_HITS), "2", "zwei Takte")
	assert_eq(burn.get_cell(DamageReportUiConfig.COLUMN_CRIT_RATE), "–", "Takte sind nie Krit")
	assert_eq(burn.get_cell(DamageReportUiConfig.COLUMN_DPS), "100", "aktive Zeit der Zeile")

	line_of(window, DamageMeterSource.OWNER_FIREBALL).get_frame().pressed.emit()
	assert_eq(shown_names(window).size(), 3, "zugeklappt")


func test_a_row_with_one_part_does_not_open() -> void:
	var window := open_window(_sample_tally())

	var wave := line_of(window, DamageMeterSource.OWNER_FIREWAVE)

	assert_false(wave.can_expand())
	assert_null(wave.get_frame())


func test_open_parts_follow_their_row_when_sorting() -> void:
	var window := open_window(_sample_tally())
	line_of(window, DamageMeterSource.OWNER_FIREBALL).get_frame().pressed.emit()

	window.get_table().get_header_button(DamageReportUiConfig.COLUMN_NAME).pressed.emit()

	assert_eq(
		shown_names(window),
		["Aschekrone", "Feuerball", "  Brand", "  Direkttreffer", "Feuerwelle"] as Array[String]
	)


func test_a_card_ability_shows_its_stage_and_transformation() -> void:
	var tally := _sample_tally()
	var wave := unlock_option("fire_wave", "Feuerwelle", UnlockAbilityEffect.Unlockable.FIREWAVE)
	tally.record_card_pick(wave, 1, 0.0)
	tally.record_card_pick(wave, 2, 0.0)
	var flood := card_option("Flutwelle", UpgradeRarity.Rarity.TRANSFORMATION)
	flood.transforms_option_id = "fire_wave"
	tally.record_card_pick(flood, 1, 0.0)

	var window := open_window(tally)

	assert_eq(
		line_of(window, DamageMeterSource.OWNER_FIREWAVE).get_stage_text(), "Stufe 2 · Flutwelle"
	)
	assert_eq(
		line_of(window, DamageMeterSource.OWNER_FIREBALL).get_stage_text(), "", "Start-Zauber"
	)


func test_a_run_without_damage_shows_the_hint_and_zeros() -> void:
	var window := open_window(new_tally(), 0.0)

	assert_true(window.get_table().is_showing_empty_hint())
	assert_eq(window.get_table().get_lines().size(), 0)
	assert_eq(window.get_head_texts(), ["0", "0", "0:00", "0", "0"] as Array[String])


func test_the_tabs_switch_between_damage_cards_and_healing() -> void:
	var window := open_window(_sample_tally())

	assert_eq(window.get_tab_titles(), ["Schaden", "Verlauf", "Karten", "Heilung"] as Array[String])
	assert_eq(window.get_selected_tab(), 0)
	assert_true(window.get_page(0).visible)
	assert_false(window.get_page(1).visible)

	window.select_tab(DamageReportWindow.Tab.HEAL)
	assert_false(window.get_page(0).visible)
	assert_true(window.get_page(DamageReportWindow.Tab.HEAL).visible)


func test_the_focus_follows_the_selected_tab() -> void:
	# Nachbesserung 2: Sonst trug „Schaden“ den Fokusrahmen weiter, während „Verlauf“ gewählt war,
	# und es sah aus wie zwei gewählte Reiter.
	var window := open_window(_sample_tally())
	var buttons := (window.get_node("%Tabs") as UiTabs).get_tab_buttons()
	assert_true(buttons[DamageReportWindow.Tab.DAMAGE].has_focus(), "beim Öffnen")

	window.select_tab(DamageReportWindow.Tab.CHART)
	assert_true(buttons[DamageReportWindow.Tab.CHART].has_focus())

	buttons[DamageReportWindow.Tab.CARDS].pressed.emit()
	assert_true(buttons[DamageReportWindow.Tab.CARDS].has_focus(), "per Klick")
	assert_true(window.get_page(DamageReportWindow.Tab.CARDS).visible)


func test_a_new_report_starts_on_the_first_tab_sorted_by_dps_and_closed() -> void:
	var window := open_window(_sample_tally())
	window.select_tab(DamageReportWindow.Tab.CARDS)
	window.get_table().get_header_button(DamageReportUiConfig.COLUMN_NAME).pressed.emit()
	line_of(window, DamageMeterSource.OWNER_FIREBALL).get_frame().pressed.emit()
	window.close()

	window.open_report(_sample_tally(), RUN_MS)

	assert_eq(window.get_selected_tab(), 0)
	assert_eq(window.get_table().get_sort_column(), DamageReportUiConfig.COLUMN_DPS)
	assert_eq(shown_names(window), ["Feuerball", "Feuerwelle", "Aschekrone"] as Array[String])


func test_the_close_button_and_escape_close_the_window() -> void:
	var window := open_window(_sample_tally())
	watch_signals(window)

	window.get_close_button().pressed.emit()
	assert_false(window.is_open())
	assert_signal_emitted(window, "closed")

	window.open_report(_sample_tally(), RUN_MS)
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	window.get_viewport().push_input(escape)
	assert_false(window.is_open(), "Esc")


func test_the_window_runs_while_the_game_is_paused() -> void:
	var window := build_window()

	assert_eq(window.process_mode, Node.PROCESS_MODE_ALWAYS)


func test_every_header_with_its_mark_and_the_widest_values_fit_their_column() -> void:
	# Feste Spaltenbreiten: Eine zu schmale Spalte schnitte Überschrift oder Zahl ab.
	var window := open_window(_sample_tally())
	await wait_for_layout()
	var table := window.get_table()
	var cell := line_of(window, DamageMeterSource.OWNER_FIREBALL).get_cell_control(
		DamageReportUiConfig.COLUMN_DAMAGE
	)
	var font := cell.get_theme_font(&"font")
	var font_size := cell.get_theme_font_size(&"font_size")
	var widest_value := 0.0
	for value_text: String in ["99,9 Tsd.", "99,9 Mio.", "100 %", "99:59", "99.999"]:
		widest_value = maxf(
			widest_value,
			font.get_string_size(value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		)

	for column in DamageReportUiConfig.ALL_COLUMNS:
		var head := table.get_header_button(column)
		var head_font := head.get_theme_font(&"font")
		var style := head.get_theme_stylebox(&"normal")
		var head_text: String = window.ui_config.column_texts[column] + " ↓"
		var needed := (
			(
				head_font
				. get_string_size(
					head_text, HORIZONTAL_ALIGNMENT_LEFT, -1, head.get_theme_font_size(&"font_size")
				)
				. x
			)
			+ style.get_margin(SIDE_LEFT)
			+ style.get_margin(SIDE_RIGHT)
		)
		assert_lt(needed, window.ui_config.column_widths_px[column], column)
	for column: StringName in [
		DamageReportUiConfig.COLUMN_DAMAGE,
		DamageReportUiConfig.COLUMN_DPS,
		DamageReportUiConfig.COLUMN_DPS_RUN,
		DamageReportUiConfig.COLUMN_HIGHEST,
		DamageReportUiConfig.COLUMN_HIGHEST_CRIT,
		DamageReportUiConfig.COLUMN_AVERAGE,
		DamageReportUiConfig.COLUMN_OVERKILL,
	]:
		assert_lt(widest_value, window.ui_config.column_widths_px[column], column)


func test_header_and_cells_line_up_in_every_column() -> void:
	var window := open_window(_sample_tally())
	line_of(window, DamageMeterSource.OWNER_FIREBALL).get_frame().pressed.emit()
	await wait_for_layout()
	var table := window.get_table()

	for line: DamageReportLine in [table.get_lines()[0], table.get_lines()[2]]:
		for column in DamageReportUiConfig.ALL_COLUMNS:
			var head := table.get_header_button(column)
			var cell := line.get_cell_control(column)
			assert_almost_eq(cell.global_position.x, head.global_position.x, 0.5, column)
			assert_almost_eq(cell.size.x, head.size.x, 0.5, column)
