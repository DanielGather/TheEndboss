extends DamageMeterPanelTestCase

# Neu (PRD Damage-Meter A5, Etappe 5): Das Live-Meter zeigt je Quelle Name, DPS seit Erhalt,
# Gesamtschaden und Anteil, darunter einen Balken (Länge = Anteil am höchsten DPS) in der Farbe der
# Quelle. Sortiert nach DPS; die Reihenfolge ändert sich erst über die Hysterese. Höchstens
# `max_rows` Zeilen, der Rest als „+ N weitere“. Ohne Schaden ein Hinweis. Es erneuert sich alle
# `refresh_interval_ms`, nicht jedes Bild.

## Luft eines Namens in seiner Spalte: Bei UI-Größe 100 % auf 1280 x 720 rundet die Schrift jedes
## Zeichen auf ganze Pixel und wird bis zu rund 10 % breiter als gemessen.
const NAME_ROOM_FACTOR: float = 1.15


func test_without_damage_the_hint_shows_and_no_row() -> void:
	var panel := build_bound_panel(new_tally())

	assert_true(panel.is_showing_empty_hint())
	assert_eq(panel.get_visible_row_views().size(), 0)
	assert_eq(panel.get_more_text(), "")
	assert_eq(panel.get_empty_hint_text(), panel.config.empty_text)


func test_each_row_shows_name_dps_total_and_share() -> void:
	var tally := new_tally()
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 30000.0)
	hit(tally, DamageMeterSource.OWNER_FIREWAVE, 10000.0)

	var panel := build_bound_panel(tally)

	assert_false(panel.is_showing_empty_hint())
	var rows := panel.get_visible_row_views()
	assert_eq(shown_names(panel), ["Feuerball", "Feuerwelle"] as Array[String])
	assert_eq(rows[0].get_dps_text(), "3.000")
	assert_eq(rows[0].get_total_text(), "30 Tsd.")
	assert_eq(rows[0].get_share_text(), "75 %")
	assert_eq(rows[1].get_dps_text(), "1.000")
	assert_eq(rows[1].get_share_text(), "25 %")
	assert_eq(panel.get_total_text(), "4.000 DPS")


func test_the_bar_is_the_share_of_the_highest_dps_in_the_color_of_the_source() -> void:
	var tally := new_tally()
	hit(tally, DamageMeterSource.OWNER_FIREWAVE, 3000.0)
	hit(tally, DamageMeterSource.OWNER_ASH_CROWN, 1000.0)

	var panel := build_bound_panel(tally)
	await wait_for_layout()

	var rows := panel.get_visible_row_views()
	assert_almost_eq(rows[0].get_bar().get_ratio(), 1.0, 0.0001)
	assert_almost_eq(rows[1].get_bar().get_ratio(), 1.0 / 3.0, 0.0001)
	var track_width := rows[1].get_bar().size.x
	assert_almost_eq(rows[1].get_bar().get_fill().size.x, track_width / 3.0, 0.5)
	assert_eq(
		rows[1].get_bar().get_fill().color,
		panel.config.owner_colors[DamageMeterSource.OWNER_ASH_CROWN]
	)


func test_rows_are_sorted_by_dps_and_keep_their_place_within_the_hysteresis() -> void:
	var tally := new_tally()
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0)
	hit(tally, DamageMeterSource.OWNER_PULSE, 950.0)
	var panel := build_bound_panel(tally)
	assert_eq(shown_names(panel), ["Feuerball", "Pulsschlag"] as Array[String])

	hit(tally, DamageMeterSource.OWNER_PULSE, 100.0)
	panel.refresh()
	assert_eq(shown_names(panel), ["Feuerball", "Pulsschlag"] as Array[String], "1050 < 1100")

	hit(tally, DamageMeterSource.OWNER_PULSE, 100.0)
	panel.refresh()
	assert_eq(shown_names(panel), ["Pulsschlag", "Feuerball"] as Array[String], "1150 > 1100")


func test_at_most_max_rows_are_shown_and_the_rest_is_counted() -> void:
	var config := config_copy()
	config.max_rows = 2
	var tally := new_tally()
	for owner_id: StringName in [
		DamageMeterSource.OWNER_FIREBALL,
		DamageMeterSource.OWNER_PULSE,
		DamageMeterSource.OWNER_FIREWAVE,
		DamageMeterSource.OWNER_FIRESTORM,
	]:
		hit(tally, owner_id, 1000.0)

	var panel := build_bound_panel(tally, config)

	assert_eq(panel.get_visible_row_views().size(), 2)
	assert_eq(panel.get_more_text(), "+ 2 weitere Quellen")


func test_one_more_row_is_named_in_the_singular() -> void:
	var config := config_copy()
	config.max_rows = 2
	var tally := new_tally()
	for owner_id: StringName in [
		DamageMeterSource.OWNER_FIREBALL,
		DamageMeterSource.OWNER_PULSE,
		DamageMeterSource.OWNER_FIREWAVE,
	]:
		hit(tally, owner_id, 1000.0)

	var panel := build_bound_panel(tally, config)

	assert_eq(panel.get_more_text(), "+ 1 weitere Quelle")


func test_a_strong_row_is_never_hidden_behind_max_rows() -> void:
	# Kette knapp beieinander liegender Zeilen (je unter 10 % Abstand): Die stärkste steht trotzdem
	# unter den gezeigten.
	var config := config_copy()
	config.max_rows = 2
	var tally := new_tally()
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0)
	hit(tally, DamageMeterSource.OWNER_PULSE, 950.0)
	hit(tally, DamageMeterSource.OWNER_FIREWAVE, 900.0)
	var panel := build_bound_panel(tally, config)

	hit(tally, DamageMeterSource.OWNER_FIREWAVE, 400.0)
	panel.refresh()

	assert_true(shown_names(panel).has("Feuerwelle"), "1300 schlägt 1000 um mehr als 10 %")


func test_the_numbers_change_only_every_refresh_interval() -> void:
	var tally := new_tally()
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0)
	var panel := build_bound_panel(tally)
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0)

	panel._process(panel.config.refresh_interval_ms / 1000.0 * 0.5)
	assert_eq(panel.get_visible_row_views()[0].get_total_text(), "1.000", "noch nicht")

	panel._process(panel.config.refresh_interval_ms / 1000.0 * 0.6)
	assert_eq(panel.get_visible_row_views()[0].get_total_text(), "2.000")


func test_with_motion_the_bar_glides_and_reduced_motion_jumps() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(false))
	var tally := new_tally()
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0)
	hit(tally, DamageMeterSource.OWNER_PULSE, 1000.0)
	var panel := build_bound_panel(tally)
	await wait_for_layout()
	var bar := panel.get_visible_row_views()[1].get_bar()
	var full_width := bar.get_fill().size.x

	hit(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0)
	panel.refresh()
	assert_almost_eq(bar.get_fill().size.x, full_width, 0.5, "gleitet noch")

	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))
	panel.refresh()
	assert_almost_eq(bar.get_fill().size.x, full_width / 2.0, 0.5, "springt")


func test_every_source_name_fits_its_column_with_room_to_spare() -> void:
	# Nachbesserung 1 zu Etappe 5: Namen wie „Herz des Vulkans“ standen abgeschnitten im Meter. Jeder
	# Name passt mit Luft für die Schrift in kleiner UI-Größe (dort rundet die Schrift breiter), auch
	# wenn alle Zahlen so breit wie möglich sind.
	var tally := new_tally()
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 99900000.0)
	var panel := build_bound_panel(tally)
	await wait_for_layout()
	var row_view := panel.get_visible_row_views()[0]
	row_view.show_row("", "99,9 Tsd.", "999 Mio.", "100 %", 1.0, Color.WHITE)
	await wait_for_layout()

	for owner_id: StringName in panel.config.owner_names:
		var source_name: String = panel.config.owner_names[owner_id]
		assert_lt(
			row_view.get_name_text_width(source_name) * NAME_ROOM_FACTOR,
			row_view.get_name_label().size.x,
			source_name
		)


func test_only_a_cut_name_shows_its_full_name_as_tooltip() -> void:
	var tally := new_tally()
	hit(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0)
	var panel := build_bound_panel(tally)
	await wait_for_layout()
	var row_view := panel.get_visible_row_views()[0]

	assert_eq(row_view.get_name_label().tooltip_text, "", "Feuerball passt")

	var long_name := "Ein sehr, sehr langer Name, der nie in die Spalte passt"
	row_view.show_row(long_name, "1", "1", "1 %", 1.0, Color.WHITE)
	assert_eq(row_view.get_name_label().tooltip_text, long_name)
	assert_ne(
		row_view.get_name_label().mouse_filter, Control.MOUSE_FILTER_IGNORE, "Tooltip braucht Maus"
	)


func test_the_header_shows_the_title_and_the_accent_line() -> void:
	var panel := build_bound_panel(new_tally())

	assert_eq(panel.get_title_text(), "Schaden")
	assert_eq(panel.get_accent_color(), panel.config.accent_color)
