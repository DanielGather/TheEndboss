class_name DamageChartModel
extends RefCounted
## Die Daten des DPS-Verlaufs (PRD Damage-Meter A6): je Quelle mit Schaden eine Linie, x = Laufzeit,
## y = DPS je Zeitfenster aus `DamageMeterTally.get_timeline()`. Von selbst an sind die
## `chart_max_lines` stärksten Quellen (nach Schaden, bei Gleichstand nach ID), weitere lassen sich
## zuschalten. Jede Linie hat Farbe (`chart_line_colors`, eigene Palette statt der fast überall
## orangen Akzentfarben) und Strichart ihres Rangs. Kartenwahlen sind Marken in der Farbe ihrer
## Seltenheit. Die Werte sind über `chart_smoothing_window_ms` geglättet: Schaden im Bereich um die
## Mitte jedes Fensters ÷ Zeit des Bereichs (anteilig je Fenster, am Rand des Laufs abgeschnitten).
##
## Ein angefangenes letztes Fenster rechnet nur mit seiner Zeit (sonst knickte jede Linie am Ende
## ein); ist es kürzer als ein halbes Fenster, zählt es mit dem davor zusammen (sonst spränge ein
## einzelner Treffer in der letzten Sekunde nach oben). Jede Linie reicht von 0 bis zur Laufzeit.
## Das Zeichnen übernimmt `DamageChart`; hier steht nur die Rechnung, deshalb ohne Fenster testbar.


## Eine Linie im Diagramm.
class Line:
	extends RefCounted
	var owner_id: StringName
	var name: String
	var color: Color
	## Strichlänge (px); 0 = durchgezogen.
	var dash_px: float
	## Effektiver Schaden der Quelle im Lauf (bestimmt den Rang).
	var total: float
	## DPS je Zeitfenster, geglättet wie gezeichnet (`DamageChartModel` kennt die Fenster).
	var window_dps: PackedFloat64Array = PackedFloat64Array()
	## (Laufzeit in ms, DPS): Anfang, Mitte jedes Fensters, Laufzeit.
	var points: PackedVector2Array = PackedVector2Array()


## Eine Kartenwahl als senkrechte Marke.
class Marker:
	extends RefCounted
	var time_ms: float
	var label: String
	var level: int
	var color: Color


## Laufzeit, bis zu der das Diagramm reicht (ms).
var run_ms: float = 0.0
## Breite der Glättung (ms); 0 = jedes Fenster für sich.
var smoothing_ms: float = 0.0
## Die Kartenwahlen in der Reihenfolge der Wahl.
var markers: Array[Marker] = []
var _lines: Array[Line] = []
var _shown: Dictionary[StringName, bool] = {}
## Obergrenze der Werte-Achse, neu gerechnet, sobald eine Linie zu- oder wegschaltet (sonst liefe
## `value_to_y` je Punkt einmal über alle Linien).
var _y_max: float = 1.0
## Beginn jedes Zeitfensters (ms), aufsteigend.
var _window_starts: PackedFloat64Array = PackedFloat64Array()


static func create(
	tally: DamageMeterTally, at_run_ms: float, meter_config: DamageMeterConfig, content: GameContent
) -> DamageChartModel:
	var model := DamageChartModel.new()
	model.run_ms = maxf(at_run_ms, 0.0)
	model.smoothing_ms = meter_config.chart_smoothing_window_ms
	var timeline := tally.get_timeline()
	var totals: Dictionary[StringName, float] = {}
	for row in tally.get_rows(model.run_ms):
		totals[row.owner_id] = row.total_effective
	var owner_ids := timeline.get_owner_ids()
	owner_ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			var total_a: float = totals.get(a, 0.0)
			var total_b: float = totals.get(b, 0.0)
			return total_a > total_b or (total_a == total_b and String(a) < String(b))
	)
	var windows := _windows_of(timeline, model.run_ms)
	var window_starts := PackedFloat64Array()
	for window in windows:
		window_starts.append(window.x)
	model._window_starts = window_starts
	var dashes := meter_config.chart_line_dash_px
	var colors := meter_config.chart_line_colors
	for rank in owner_ids.size():
		var line := Line.new()
		line.owner_id = owner_ids[rank]
		line.name = meter_config.owner_names.get(line.owner_id, String(line.owner_id))
		line.color = colors[rank % colors.size()]
		line.dash_px = dashes[rank % dashes.size()]
		line.total = totals.get(line.owner_id, 0.0)
		model._fill_points(line, timeline, windows)
		model._lines.append(line)
		model._shown[line.owner_id] = rank < meter_config.chart_max_lines
	model._update_y_max()
	for pick in tally.get_card_picks():
		var marker := Marker.new()
		marker.time_ms = pick.run_ms
		marker.label = pick.label
		marker.level = pick.level
		marker.color = content.dungeon.upgrade_pool.get_color(pick.rarity)
		model.markers.append(marker)
	return model


## Ob es etwas zu zeichnen gibt (Schaden und Laufzeit).
func has_data() -> bool:
	return run_ms > 0.0 and not _lines.is_empty()


## Alle Linien, die stärkste zuerst.
func get_lines() -> Array[Line]:
	var lines: Array[Line] = []
	lines.assign(_lines)
	return lines


## Die eingeschalteten Linien, die stärkste zuerst.
func get_visible_lines() -> Array[Line]:
	var lines: Array[Line] = []
	for line in _lines:
		if _shown.get(line.owner_id, false):
			lines.append(line)
	return lines


func is_line_visible(owner_id: StringName) -> bool:
	return _shown.get(owner_id, false)


func set_line_visible(owner_id: StringName, is_shown: bool) -> void:
	if not _shown.has(owner_id):
		return
	_shown[owner_id] = is_shown
	_update_y_max()


## Obergrenze der Werte-Achse: rund (`DamageChartPath.nice_ceiling`) über dem höchsten DPS der
## eingeschalteten Linien; ohne Linie 1.
func get_y_max() -> float:
	return _y_max


func time_to_x(time_ms: float, plot: Rect2) -> float:
	if run_ms <= 0.0:
		return plot.position.x
	return plot.position.x + plot.size.x * clampf(time_ms / run_ms, 0.0, 1.0)


func x_to_time(x: float, plot: Rect2) -> float:
	if plot.size.x <= 0.0:
		return 0.0
	return run_ms * clampf((x - plot.position.x) / plot.size.x, 0.0, 1.0)


func value_to_y(dps: float, plot: Rect2) -> float:
	return plot.end.y - plot.size.y * clampf(dps / get_y_max(), 0.0, 1.0)


## Die Marken der Zeit-Achse (ms), ab 0 in Schritten aus `chart_time_steps_s`.
func get_time_ticks(ui_config: DamageReportUiConfig) -> PackedFloat64Array:
	var step_ms := (
		DamageChartPath.pick_time_step(
			run_ms / 1000.0, ui_config.chart_time_steps_s, ui_config.chart_max_time_ticks
		)
		* 1000.0
	)
	var ticks := PackedFloat64Array()
	var tick := 0.0
	while tick <= run_ms and ticks.size() <= ui_config.chart_max_time_ticks:
		ticks.append(tick)
		tick += step_ms
	return ticks


## Die Marken der Werte-Achse: 0 bis `get_y_max` in `chart_value_ticks` gleichen Schritten.
func get_value_ticks(ui_config: DamageReportUiConfig) -> PackedFloat64Array:
	var ticks := PackedFloat64Array()
	for index in ui_config.chart_value_ticks + 1:
		ticks.append(get_y_max() * index / ui_config.chart_value_ticks)
	return ticks


## Text beim Überfahren: Zeitpunkt, Karten im Umkreis von `tolerance_ms` und der DPS jeder
## eingeschalteten Linie im Zeitfenster unter dem Zeiger, die höchste zuerst.
func get_hover_text(
	time_ms: float,
	tolerance_ms: float,
	meter_config: DamageMeterConfig,
	ui_config: DamageReportUiConfig
) -> String:
	var texts := PackedStringArray([ElapsedTimeFormat.format_elapsed(time_ms / 1000.0)])
	if smoothing_ms > 0.0:
		texts.append(
			ui_config.chart_hover_smoothing_format.format(
				{"seconds": UpgradeStrengthTexts.format_number(smoothing_ms / 1000.0)}
			)
		)
	for marker in markers:
		if absf(marker.time_ms - time_ms) <= tolerance_ms:
			texts.append(
				ui_config.chart_hover_card_format.format(
					{"card": marker.label, "level": str(marker.level)}
				)
			)
	var window := _window_at(time_ms)
	var shown := get_visible_lines()
	shown.sort_custom(
		func(a: Line, b: Line) -> bool: return a.window_dps[window] > b.window_dps[window]
	)
	for line in shown:
		(
			texts
			. append(
				(
					ui_config
					. chart_hover_value_format
					. format(
						{
							"name": line.name,
							"dps":
							DamageMeterTexts.format_rate(line.window_dps[window], meter_config),
						}
					)
				)
			)
		)
	return "\n".join(texts)


## Die Zeitfenster als (Beginn, Länge) in ms bis zur Laufzeit: das letzte nur so lang wie die Zeit,
## die davon vergangen ist, und kürzer als ein halbes Fenster mit dem davor zusammen.
static func _windows_of(timeline: DamageMeterTimeline, until_ms: float) -> Array[Vector2]:
	var windows: Array[Vector2] = []
	if until_ms <= 0.0:
		return windows
	var width := timeline.bucket_ms
	var count := maxi(ceili(until_ms / width), timeline.get_bucket_count())
	for index in count:
		var start := index * width
		windows.append(Vector2(start, clampf(until_ms - start, 0.0, width)))
	var last := windows[windows.size() - 1]
	if windows.size() >= 2 and last.y < width / 2.0:
		windows.pop_back()
		var joined := windows[windows.size() - 1]
		joined.y += last.y
		windows[windows.size() - 1] = joined
	return windows


## DPS je Fenster (geglättet) und die Punkte der Linie (Anfang, Mitte jedes Fensters, Laufzeit).
func _fill_points(line: Line, timeline: DamageMeterTimeline, windows: Array[Vector2]) -> void:
	var series := timeline.get_series(line.owner_id)
	var amounts := PackedFloat64Array()
	for index in windows.size():
		var amount := 0.0
		var first_bucket := floori(windows[index].x / timeline.bucket_ms)
		var last_bucket := series.size() - 1 if index == windows.size() - 1 else first_bucket
		for bucket in range(first_bucket, mini(last_bucket + 1, series.size())):
			amount += series[bucket]
		amounts.append(amount)
	var window_dps := PackedFloat64Array()
	var points := PackedVector2Array()
	for index in windows.size():
		var center := windows[index].x + windows[index].y / 2.0
		window_dps.append(_smoothed_dps(windows, amounts, index, center))
		points.append(Vector2(center, window_dps[index]))
	if not points.is_empty():
		points.insert(0, Vector2(0.0, window_dps[0]))
		points.append(Vector2(run_ms, window_dps[window_dps.size() - 1]))
	line.window_dps = window_dps
	line.points = points


## DPS um die Mitte dieses Fensters: der Schaden aller Fenster im Bereich `smoothing_ms` um
## `center` (anteilig, als wäre er im Fenster gleich verteilt) ÷ Zeit des Bereichs. Schaden ÷ Zeit
## statt Mittel der Fenster-DPS, weil das letzte Fenster kürzer oder länger sein kann. Ohne Glättung
## (oder breiter als der Bereich) nur das Fenster selbst.
func _smoothed_dps(
	windows: Array[Vector2], amounts: PackedFloat64Array, index: int, center: float
) -> float:
	var from_ms := center - smoothing_ms / 2.0
	var to_ms := center + smoothing_ms / 2.0
	if smoothing_ms <= windows[index].y:
		from_ms = windows[index].x
		to_ms = windows[index].x + windows[index].y
	var amount := 0.0
	var covered_ms := 0.0
	for window_index in windows.size():
		var window := windows[window_index]
		var overlap := minf(to_ms, window.x + window.y) - maxf(from_ms, window.x)
		if overlap <= 0.0 or window.y <= 0.0:
			continue
		amount += amounts[window_index] * overlap / window.y
		covered_ms += overlap
	return amount / (covered_ms / 1000.0) if covered_ms > 0.0 else 0.0


func _update_y_max() -> void:
	var highest := 0.0
	for line in get_visible_lines():
		for dps in line.window_dps:
			highest = maxf(highest, dps)
	_y_max = DamageChartPath.nice_ceiling(highest)


func _window_at(time_ms: float) -> int:
	var window := 0
	for index in _window_starts.size():
		if _window_starts[index] <= time_ms:
			window = index
	return window
