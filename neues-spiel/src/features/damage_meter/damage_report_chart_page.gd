class_name DamageReportChartPage
extends VBoxContainer
## Der Reiter „Verlauf“ des Auswertungsfensters (PRD Damage-Meter A6): eine Erklärung, das Diagramm
## (`DamageChart`) und darunter je Quelle mit Schaden ein Schalter mit Linienprobe, die stärkste
## zuerst. Die `chart_max_lines` stärksten sind an; ein Klick schaltet eine Linie zu oder weg. Ohne
## Schaden steht ein Hinweis statt des Diagramms. Jede neue Auswertung beginnt wieder mit den
## stärksten.

var _meter_config: DamageMeterConfig
var _ui_config: DamageReportUiConfig
var _content: GameContent
var _model: DamageChartModel = null
var _hint: Label
var _empty: Label
var _chart: DamageChart
var _legend: HFlowContainer
var _switches: Array[CheckBox] = []


func setup(
	meter_config: DamageMeterConfig, ui_config: DamageReportUiConfig, content: GameContent
) -> void:
	_meter_config = meter_config
	_ui_config = ui_config
	_content = content
	_hint = _label(ui_config.chart_hint_text)
	_empty = _label(ui_config.chart_empty_text)
	_chart = DamageChart.new()
	_chart.setup(meter_config, ui_config)
	_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_legend = HFlowContainer.new()
	_legend.theme_type_variation = &"WideGapHBox"
	for child: Control in [_hint, _empty, _chart, _legend]:
		add_child(child)


## Zeigt den Verlauf dieses Zählwerks bis zur Laufzeit `run_ms` (ms).
func show_tally(tally: DamageMeterTally, run_ms: float) -> void:
	_model = DamageChartModel.create(tally, run_ms, _meter_config, _content)
	var has_data := _model.has_data()
	_hint.visible = has_data
	_empty.visible = not has_data
	_chart.visible = has_data
	_chart.show_model(_model)
	_fill_legend()


func get_model() -> DamageChartModel:
	return _model


func get_chart() -> DamageChart:
	return _chart


## Die Schalter unter dem Diagramm, die stärkste Quelle zuerst.
func get_legend_switches() -> Array[CheckBox]:
	var switches: Array[CheckBox] = []
	switches.assign(_switches)
	return switches


func is_showing_empty_hint() -> bool:
	return _empty.visible


func _fill_legend() -> void:
	for old_child in _legend.get_children():
		_legend.remove_child(old_child)
		old_child.queue_free()
	_switches.clear()
	if not _model.has_data():
		return
	for line in _model.get_lines():
		var entry := HBoxContainer.new()
		var swatch := DamageChartSwatch.new()
		swatch.custom_minimum_size = _ui_config.chart_swatch_size_px
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.show_line(
			line.color,
			line.dash_px,
			_ui_config.chart_line_gap_px,
			_meter_config.chart_line_width_px
		)
		entry.add_child(swatch)
		var switch := CheckBox.new()
		switch.text = line.name
		switch.tooltip_text = _ui_config.chart_switch_tooltip
		switch.button_pressed = _model.is_line_visible(line.owner_id)
		switch.toggled.connect(_on_switch_toggled.bind(line.owner_id))
		entry.add_child(switch)
		_legend.add_child(entry)
		_switches.append(switch)


func _on_switch_toggled(is_on: bool, owner_id: StringName) -> void:
	_model.set_line_visible(owner_id, is_on)
	_chart.queue_redraw()


func _label(text: String) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"DimLabel"
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
