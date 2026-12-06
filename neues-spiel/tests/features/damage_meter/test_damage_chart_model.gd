extends DamageReportTestCase

# Neu (PRD Damage-Meter A6 „DPS-Verlauf“, Etappe 7): Die Daten des Diagramms. Von selbst an sind
# die `chart_max_lines` stärksten Quellen (nach Schaden), weitere lassen sich zuschalten. Jede Linie
# hat die Farbe ihrer Quelle und eine eigene Strichart. x = Laufzeit, y = DPS je Zeitfenster; ein
# angefangenes letztes Fenster rechnet nur mit seiner Zeit. Kartenwahlen sind senkrechte Marken;
# der Hover-Text nennt Zeitpunkt, Karte und Werte. Nachbesserung 2: Die Linien sind über
# `chart_smoothing_window_ms` geglättet (Schaden ÷ Zeit im Bereich um jedes Fenster) und haben
# Farben aus einer eigenen Palette nach Rang. Die Tests der einzelnen Fenster rechnen ungeglättet.

const PLOT: Rect2 = Rect2(100.0, 50.0, 600.0, 300.0)

var meter_config: DamageMeterConfig = preload(
	"res://src/config/damage_meter/damage_meter_config.tres"
)
var ui_config: DamageReportUiConfig = preload(
	"res://src/config/damage_meter/damage_report_ui_config.tres"
)


## Das Modell ohne Glättung (jedes Fenster für sich).
func _model(tally: DamageMeterTally, run_ms: float) -> DamageChartModel:
	return _smoothed_model(tally, run_ms, 0.0)


func _smoothed_model(
	tally: DamageMeterTally, run_ms: float, smoothing_ms: float
) -> DamageChartModel:
	var config := meter_config.duplicate() as DamageMeterConfig
	config.chart_smoothing_window_ms = smoothing_ms
	return DamageChartModel.create(tally, run_ms, config, game_content)


func _hit_at(tally: DamageMeterTally, owner_id: StringName, amount: float, run_ms: float) -> void:
	var source := DamageMeterSource.create(owner_id, DamageMeterSource.PART_DIRECT)
	tally.record_hit(source, amount, 0.0, false, false, false, run_ms)


func _owner_ids(lines: Array[DamageChartModel.Line]) -> Array[StringName]:
	var owner_ids: Array[StringName] = []
	for line in lines:
		owner_ids.append(line.owner_id)
	return owner_ids


## Sieben Quellen mit fallendem Schaden: Feuerball am stärksten, Funkenseelen am schwächsten.
func _seven_sources() -> DamageMeterTally:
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
	for index in owners.size():
		_hit_at(tally, owners[index], 7000.0 - index * 1000.0, 1000.0)
	return tally


func test_the_strongest_sources_are_on_and_the_rest_can_be_switched_on() -> void:
	var model := _model(_seven_sources(), 10000.0)

	assert_eq(model.get_lines().size(), 7)
	assert_eq(
		_owner_ids(model.get_visible_lines()),
		(
			[
				DamageMeterSource.OWNER_FIREBALL,
				DamageMeterSource.OWNER_FIREWAVE,
				DamageMeterSource.OWNER_FLAME_CLOAK,
				DamageMeterSource.OWNER_METEOR_SHOWER,
				DamageMeterSource.OWNER_FIRESTORM,
			]
			as Array[StringName]
		)
	)

	model.set_line_visible(DamageMeterSource.OWNER_SPARK_SOULS, true)
	model.set_line_visible(DamageMeterSource.OWNER_FIREBALL, false)

	assert_eq(model.get_visible_lines().size(), 5)
	assert_true(model.is_line_visible(DamageMeterSource.OWNER_SPARK_SOULS))
	assert_false(model.is_line_visible(DamageMeterSource.OWNER_FIREBALL))


func test_equal_damage_is_ordered_by_id() -> void:
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREWAVE, 500.0, 1000.0)
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 500.0, 1000.0)

	var model := _model(tally, 10000.0)

	assert_eq(
		_owner_ids(model.get_lines()),
		[DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.OWNER_FIREWAVE] as Array[StringName]
	)


func test_each_line_has_a_color_of_the_chart_palette_and_its_own_dash_by_rank() -> void:
	# Nachbesserung 2: Die Akzentfarben der Feuer-Quellen sind fast alle Orange; das Diagramm nimmt
	# seine eigene Palette nach Rang, die Tabelle behält die Akzentfarben.
	var model := _model(_seven_sources(), 10000.0)
	var lines := model.get_lines()
	var dashes := meter_config.chart_line_dash_px
	var colors := meter_config.chart_line_colors

	for index in lines.size():
		assert_eq(lines[index].color, colors[index % colors.size()])
		assert_eq(lines[index].dash_px, dashes[index % dashes.size()])
	for index in range(1, lines.size()):
		assert_ne(lines[index].color, lines[index - 1].color)
	assert_eq(lines[0].name, "Feuerball")
	for index in range(1, mini(lines.size(), dashes.size())):
		assert_ne(lines[index].dash_px, lines[index - 1].dash_px)


func test_points_are_dps_per_window_and_the_last_window_counts_only_its_time() -> void:
	# Fenster 5 s: 0–5 s 500 Schaden = 100 DPS, 5–10 s nichts, 10–13 s 600 Schaden in 3 s = 200 DPS.
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 500.0, 1000.0)
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 600.0, 12000.0)

	var line := _model(tally, 13000.0).get_lines()[0]

	assert_eq(
		line.points,
		PackedVector2Array(
			[
				Vector2(0, 100),
				Vector2(2500, 100),
				Vector2(7500, 0),
				Vector2(11500, 200),
				Vector2(13000, 200),
			]
		)
	)


func test_a_last_window_shorter_than_half_joins_the_one_before() -> void:
	# 10–11 s ist nur 1 s lang: Es zählt mit 5–10 s zusammen, 600 Schaden in 6 s = 100 DPS.
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 500.0, 1000.0)
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 600.0, 10500.0)

	var line := _model(tally, 11000.0).get_lines()[0]

	assert_eq(
		line.points,
		PackedVector2Array(
			[Vector2(0, 100), Vector2(2500, 100), Vector2(8000, 100), Vector2(11000, 100)]
		)
	)


func test_time_maps_to_x_and_dps_maps_to_y() -> void:
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 8700.0, 1000.0)
	var model := _model(tally, 60000.0)

	# 8.700 Schaden im ersten Fenster = 1.740 DPS, gerundet auf 2.000 als Obergrenze.
	assert_eq(model.get_y_max(), 2000.0)
	assert_eq(model.time_to_x(0.0, PLOT), 100.0)
	assert_eq(model.time_to_x(30000.0, PLOT), 400.0)
	assert_eq(model.time_to_x(60000.0, PLOT), 700.0)
	assert_eq(model.x_to_time(400.0, PLOT), 30000.0)
	assert_eq(model.value_to_y(0.0, PLOT), 350.0)
	assert_eq(model.value_to_y(1000.0, PLOT), 200.0)
	assert_eq(model.value_to_y(2000.0, PLOT), 50.0)


func test_the_axes_have_time_and_value_ticks() -> void:
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 8700.0, 1000.0)
	var model := _model(tally, 754000.0)

	assert_eq(
		model.get_time_ticks(ui_config),
		PackedFloat64Array([0.0, 120000.0, 240000.0, 360000.0, 480000.0, 600000.0, 720000.0])
	)
	assert_eq(
		ElapsedTimeFormat.format_elapsed(model.get_time_ticks(ui_config)[6] / 1000.0), "12:00"
	)
	assert_eq(
		model.get_value_ticks(ui_config), PackedFloat64Array([0.0, 500.0, 1000.0, 1500.0, 2000.0])
	)


func test_hidden_lines_do_not_raise_the_value_axis() -> void:
	var model := _model(_seven_sources(), 5000.0)

	model.set_line_visible(DamageMeterSource.OWNER_FIREBALL, false)

	# Stärkste sichtbare Linie: Feuerwelle, 6.000 Schaden in 5 s = 1.200 DPS.
	assert_eq(model.get_y_max(), 2000.0)
	for line in model.get_visible_lines():
		model.set_line_visible(line.owner_id, false)
	assert_eq(model.get_y_max(), 1.0)
	# Wieder an: Die Obergrenze folgt (7.000 Schaden in 5 s = 1.400 DPS).
	model.set_line_visible(DamageMeterSource.OWNER_FIREBALL, true)
	assert_eq(model.get_y_max(), 2000.0)
	assert_eq(model.value_to_y(1000.0, PLOT), 200.0)


func test_card_picks_become_markers_with_their_rarity_color() -> void:
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 500.0, 1000.0)
	tally.record_card_pick(card_option("Feuersturm", UpgradeRarity.Rarity.FUSION), 2, 30000.0)

	var model := _model(tally, 60000.0)

	assert_eq(model.markers.size(), 1)
	assert_eq(model.markers[0].time_ms, 30000.0)
	assert_eq(model.markers[0].label, "Feuersturm")
	assert_eq(model.markers[0].level, 2)
	assert_eq(
		model.markers[0].color,
		game_content.dungeon.upgrade_pool.get_color(UpgradeRarity.Rarity.FUSION)
	)


func test_the_hover_text_names_time_card_and_the_values_of_the_shown_lines() -> void:
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 500.0, 6000.0)
	_hit_at(tally, DamageMeterSource.OWNER_FIREWAVE, 1000.0, 7000.0)
	tally.record_card_pick(
		unlock_option("fire_wave", "Feuerwelle", UnlockAbilityEffect.Unlockable.FIREWAVE), 1, 5000.0
	)
	var model := _model(tally, 10000.0)

	assert_eq(
		model.get_hover_text(5500.0, 1000.0, meter_config, ui_config),
		"0:05\nKarte: Feuerwelle (Stufe 1)\nFeuerwelle: 200 DPS\nFeuerball: 100 DPS"
	)
	# Weit weg von der Marke: keine Karte; versteckte Linien fehlen.
	model.set_line_visible(DamageMeterSource.OWNER_FIREWAVE, false)
	assert_eq(
		model.get_hover_text(9000.0, 1000.0, meter_config, ui_config), "0:09\nFeuerball: 100 DPS"
	)


func test_a_run_without_damage_has_no_data() -> void:
	assert_false(_model(new_tally(), 10000.0).has_data())
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 500.0, 0.0)
	assert_false(_model(tally, 0.0).has_data())
	assert_true(_model(tally, 1000.0).has_data())


# --- Glättung (Nachbesserung 2) ---


func _dps_of(line: DamageChartModel.Line) -> Array[float]:
	var values: Array[float] = []
	for point in line.points:
		values.append(point.y)
	return values


func test_smoothing_spreads_a_spike_over_its_neighbours() -> void:
	# Fenster 5 s, Glättung 10 s: je Fenster zählt der Schaden von 5 s davor bis 5 s danach (anteilig,
	# am Rand des Laufs abgeschnitten). 1.000 Schaden nur im Fenster 5–10 s:
	# 0–5 s: Bereich 0–7,5 s, darin 500 → 66,7; 5–10 s: 2,5–12,5 s, 1.000 → 100;
	# 10–15 s: 7,5–17,5 s, 500 → 50; 15–20 s: 12,5–20 s, nichts → 0.
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0, 7000.0)

	var line := _smoothed_model(tally, 20000.0, 10000.0).get_lines()[0]

	var expected: Array[float] = [66.667, 66.667, 100.0, 50.0, 0.0, 0.0]
	var values := _dps_of(line)
	assert_eq(values.size(), expected.size())
	for index in expected.size():
		assert_almost_eq(values[index], expected[index], 0.01, str(index))
	assert_almost_eq(line.window_dps[1], 100.0, 0.01, "Hover und Achse rechnen mit demselben Wert")


func test_smoothing_keeps_an_even_dps_even_with_a_short_last_window() -> void:
	# 100 DPS durchgehend, das letzte Fenster nur 3 s lang: geglättet überall 100.
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 500.0, 1000.0)
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 500.0, 6000.0)
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 300.0, 11000.0)

	var line := _smoothed_model(tally, 13000.0, 10000.0).get_lines()[0]

	for value in _dps_of(line):
		assert_almost_eq(value, 100.0, 0.01)


func test_smoothing_lowers_the_value_axis_to_the_smoothed_peak() -> void:
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0, 7000.0)

	assert_eq(_model(tally, 20000.0).get_y_max(), 200.0, "ungeglättet 200 DPS")
	assert_eq(_smoothed_model(tally, 20000.0, 10000.0).get_y_max(), 100.0)


func test_the_hover_text_names_the_smoothing() -> void:
	var tally := new_tally()
	_hit_at(tally, DamageMeterSource.OWNER_FIREBALL, 1000.0, 7000.0)
	var model := _smoothed_model(tally, 20000.0, 10000.0)

	assert_eq(
		model.get_hover_text(7500.0, 0.0, meter_config, ui_config),
		"0:07\nMittel über 10 s\nFeuerball: 100 DPS"
	)
	assert_eq(
		_model(tally, 20000.0).get_hover_text(7500.0, 0.0, meter_config, ui_config),
		"0:07\nFeuerball: 200 DPS",
		"ohne Glättung kein Hinweis"
	)
