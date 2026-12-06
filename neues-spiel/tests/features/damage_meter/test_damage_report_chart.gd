extends DamageReportTestCase

# Neu (PRD Damage-Meter A6 „DPS-Verlauf“, Etappe 7): Der Reiter „Verlauf“ zeigt das Diagramm und
# darunter je Quelle einen Schalter mit Linienprobe (Farbe und Strichart). Die stärksten sind an,
# ein Klick schaltet eine Linie zu oder weg. Ohne Schaden steht ein Hinweis statt des Diagramms.


func _tally_with(count: int) -> DamageMeterTally:
	var tally := new_tally()
	var owners: Array[StringName] = [
		DamageMeterSource.OWNER_FIREBALL,
		DamageMeterSource.OWNER_FIREWAVE,
		DamageMeterSource.OWNER_FLAME_CLOAK,
		DamageMeterSource.OWNER_METEOR_SHOWER,
		DamageMeterSource.OWNER_FIRESTORM,
		DamageMeterSource.OWNER_VULCAN_HEART,
		DamageMeterSource.OWNER_SPARK_SOULS,
	]
	for index in count:
		hit(tally, owners[index], 7000.0 - index * 1000.0)
	return tally


func test_the_chart_tab_sits_after_damage() -> void:
	var window := open_window(_tally_with(1))

	assert_eq(window.get_tab_titles()[DamageReportWindow.Tab.CHART], "Verlauf")
	window.select_tab(DamageReportWindow.Tab.CHART)
	assert_true(window.get_page(DamageReportWindow.Tab.CHART).visible)


func test_the_legend_has_a_switch_per_source_and_the_strongest_are_on() -> void:
	var window := open_window(_tally_with(7))
	var page := window.get_chart_page()

	var switches := page.get_legend_switches()

	assert_eq(switches.size(), 7)
	var pressed: Array[bool] = []
	for switch in switches:
		pressed.append(switch.button_pressed)
	assert_eq(pressed, [true, true, true, true, true, false, false] as Array[bool])
	assert_eq(switches[0].text, "Feuerball")


func test_a_click_on_a_switch_shows_or_hides_its_line() -> void:
	var window := open_window(_tally_with(7))
	var page := window.get_chart_page()
	var switches := page.get_legend_switches()

	switches[6].button_pressed = true
	switches[0].button_pressed = false

	assert_true(page.get_model().is_line_visible(DamageMeterSource.OWNER_SPARK_SOULS))
	assert_false(page.get_model().is_line_visible(DamageMeterSource.OWNER_FIREBALL))


func test_without_damage_the_hint_replaces_the_chart() -> void:
	var window := open_window(new_tally(), 0.0)
	var page := window.get_chart_page()

	assert_true(page.is_showing_empty_hint())
	assert_false(page.get_chart().visible)
	assert_eq(page.get_legend_switches().size(), 0)


func test_the_chart_answers_hover_with_the_values_under_the_pointer() -> void:
	var window := open_window(_tally_with(2))
	window.select_tab(DamageReportWindow.Tab.CHART)
	await wait_for_layout()
	var chart := window.get_chart_page().get_chart()
	var plot := chart.get_plot_rect()
	var model := window.get_chart_page().get_model()

	# Im ersten Fenster (0–5 s) geglättet über 20 s: 7.000 Schaden in 0–10 s (am Rand des Laufs
	# abgeschnitten) = 700 DPS.
	var text := chart.get_tooltip(Vector2(model.time_to_x(2500.0, plot), plot.get_center().y))

	assert_string_contains(text, "0:02")
	assert_string_contains(text, "Mittel über 20 s")
	assert_string_contains(text, "Feuerball: 700 DPS")
	assert_eq(chart.get_tooltip(Vector2(1.0, 1.0)), "")


func test_a_new_report_switches_the_lines_back_to_the_strongest() -> void:
	var window := open_window(_tally_with(7))
	window.get_chart_page().get_legend_switches()[6].button_pressed = true
	window.close()

	window.open_report(_tally_with(7), RUN_MS)

	assert_false(window.get_chart_page().get_legend_switches()[6].button_pressed)
