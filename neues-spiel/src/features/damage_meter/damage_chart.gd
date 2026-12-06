class_name DamageChart
extends Control
## Zeichnet den DPS-Verlauf (PRD Damage-Meter A6) mit `_draw()`: links die Werte-Achse (kompakte
## Zahlen), unten die Zeit (m:ss), waagrechte Hilfslinien, senkrechte Marken der Kartenwahlen in der
## Farbe ihrer Seltenheit, je eingeschalteter Linie Farbe und Strichart, rechts am Linienende der
## Name (mit Farbstrich davor, Namen auseinandergeschoben). Der Zeiger zieht eine senkrechte Linie;
## der Tooltip nennt Zeitpunkt, Karte und Werte (`DamageChartModel.get_hover_text`). Alle Zahlen
## rechnet das Modell; hier wird nur gezeichnet.

## Breite der Achsen, Hilfslinien und Marken: negativ = immer genau ein Bildschirmpixel, auch bei
## UI 80 % (sonst fielen Linien von 1 px beim Verkleinern stellenweise weg).
const HAIRLINE: float = -1.0

var _meter_config: DamageMeterConfig
var _ui_config: DamageReportUiConfig
var _model: DamageChartModel = null
## x des Zeigers über der Zeichenfläche; negativ ohne Zeiger.
var _hover_x: float = -1.0


func setup(meter_config: DamageMeterConfig, ui_config: DamageReportUiConfig) -> void:
	_meter_config = meter_config
	_ui_config = ui_config
	custom_minimum_size.y = ui_config.chart_height_px
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(_clear_hover)


func show_model(model: DamageChartModel) -> void:
	_model = model
	_hover_x = -1.0
	queue_redraw()


## Die Zeichenfläche ohne Achsenbeschriftung und Namen.
func get_plot_rect() -> Rect2:
	var line_height := _font().get_height(_font_size())
	var top := line_height / 2.0
	var bottom := size.y - line_height - _ui_config.chart_label_gap_px
	var left := _ui_config.chart_value_axis_px
	var right := size.x - _ui_config.chart_name_column_px
	return Rect2(left, top, maxf(right - left, 1.0), maxf(bottom - top, 1.0))


func _get_tooltip(at_position: Vector2) -> String:
	var plot := get_plot_rect()
	if _model == null or not _model.has_data() or not plot.has_point(at_position):
		return ""
	var tolerance_ms := _ui_config.chart_marker_hover_px / plot.size.x * _model.run_ms
	return _model.get_hover_text(
		_model.x_to_time(at_position.x, plot), tolerance_ms, _meter_config, _ui_config
	)


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	var plot := get_plot_rect()
	_hover_x = motion.position.x if plot.has_point(motion.position) else -1.0
	queue_redraw()


func _draw() -> void:
	if _model == null or not _model.has_data():
		return
	var plot := get_plot_rect()
	_draw_value_axis(plot)
	_draw_time_axis(plot)
	for marker in _model.markers:
		var x := _model.time_to_x(marker.time_ms, plot)
		var color := Color(marker.color, _ui_config.chart_marker_alpha)
		draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), color, HAIRLINE)
		draw_circle(Vector2(x, plot.position.y), _ui_config.chart_marker_dot_px, color)
	var lines := _model.get_visible_lines()
	for line_index in range(lines.size() - 1, -1, -1):
		_draw_line(lines[line_index], plot)
	_draw_names(lines, plot)
	if _hover_x >= 0.0:
		draw_line(
			Vector2(_hover_x, plot.position.y),
			Vector2(_hover_x, plot.end.y),
			_ui_config.chart_hover_color,
			HAIRLINE
		)


func _draw_value_axis(plot: Rect2) -> void:
	var font := _font()
	var font_size := _font_size()
	var color := _label_color()
	for tick in _model.get_value_ticks(_ui_config):
		var y := _model.value_to_y(tick, plot)
		var grid_color := (
			_ui_config.chart_axis_color if tick == 0.0 else _ui_config.chart_grid_color
		)
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), grid_color, HAIRLINE)
		var text := DamageMeterTexts.format_rate(tick, _meter_config)
		var width := plot.position.x - _ui_config.chart_label_gap_px
		var baseline := y + font.get_ascent(font_size) / 2.0 - 1.0
		draw_string(
			font, Vector2(0.0, baseline), text, HORIZONTAL_ALIGNMENT_RIGHT, width, font_size, color
		)


func _draw_time_axis(plot: Rect2) -> void:
	var font := _font()
	var font_size := _font_size()
	var color := _label_color()
	draw_line(
		plot.position, Vector2(plot.position.x, plot.end.y), _ui_config.chart_axis_color, HAIRLINE
	)
	var baseline := plot.end.y + _ui_config.chart_label_gap_px + font.get_ascent(font_size)
	for tick in _model.get_time_ticks(_ui_config):
		var x := _model.time_to_x(tick, plot)
		draw_line(
			Vector2(x, plot.end.y),
			Vector2(x, plot.end.y + _ui_config.chart_tick_px),
			_ui_config.chart_axis_color,
			HAIRLINE
		)
		var text := ElapsedTimeFormat.format_elapsed(tick / 1000.0)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(
			font,
			Vector2(clampf(x - width / 2.0, 0.0, size.x - width), baseline),
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			color
		)


func _draw_line(line: DamageChartModel.Line, plot: Rect2) -> void:
	var screen := PackedVector2Array()
	for point in line.points:
		screen.append(Vector2(_model.time_to_x(point.x, plot), _model.value_to_y(point.y, plot)))
	var segments := DamageChartPath.dash_segments(
		screen, line.dash_px, _ui_config.chart_line_gap_px
	)
	DamageChartPath.draw_segments(self, segments, line.color, _meter_config.chart_line_width_px)


## Die Namen rechts neben dem Linienende, auseinandergeschoben, mit Farbstrich davor; der Name
## selbst in Schriftfarbe (Regel 14: Text in der Akzentfarbe nur mit genug Kontrast).
func _draw_names(lines: Array[DamageChartModel.Line], plot: Rect2) -> void:
	var font := _font()
	var font_size := _font_size()
	var ends := PackedFloat32Array()
	for line in lines:
		ends.append(_model.value_to_y(line.points[line.points.size() - 1].y, plot))
	var spread := DamageChartPath.spread_labels(
		ends, font.get_height(font_size), plot.position.y, plot.end.y
	)
	var stub_start := plot.end.x + _ui_config.chart_label_gap_px
	var stub_end := stub_start + _ui_config.chart_name_stub_px
	for index in lines.size():
		var y := spread[index]
		draw_line(
			Vector2(stub_start, y),
			Vector2(stub_end, y),
			lines[index].color,
			_ui_config.chart_stub_width_px
		)
		var text_x := stub_end + _ui_config.chart_label_gap_px
		draw_string(
			font,
			Vector2(text_x, y + font.get_ascent(font_size) / 2.0 - 1.0),
			lines[index].name,
			HORIZONTAL_ALIGNMENT_LEFT,
			size.x - text_x,
			font_size,
			_label_color()
		)


func _clear_hover() -> void:
	_hover_x = -1.0
	queue_redraw()


func _font() -> Font:
	return get_theme_font(&"font", &"Label")


func _font_size() -> int:
	return get_theme_font_size(&"font_size", &"HintLabel")


func _label_color() -> Color:
	return get_theme_color(&"font_color", &"Label")
