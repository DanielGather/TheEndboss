class_name DamageReportTable
extends VBoxContainer
## Die Tabelle der Quellen im Auswertungsfenster (PRD Damage-Meter A6): je Quelle eine Zeile mit
## Name (Marker in der Farbe der Quelle, bei Karten-Fähigkeiten Stufe und Wandlung darunter) und den
## zwölf Wertspalten (`DamageReportColumns`). Die Überschriften sind Knöpfe: Ein Klick sortiert nach
## der Spalte (Zahlen absteigend, Namen aufsteigend), ein zweiter dreht die Richtung; ein Pfeil
## zeigt Spalte und Richtung. Gleiche Werte stehen immer in derselben Reihenfolge (nach ID), denn
## `sort_custom` ist nicht stabil. Eine Quelle mit mehreren Teilen klappt per Klick (oder Enter)
## auf; ihre Teile stehen eingerückt darunter, mit denselben Spalten und nach derselben Spalte
## sortiert.
##
## Alle Spalten sind fest breit (`column_widths_px`), Überschrift und Zellen teilen dieselben
## Breiten: So stehen sie untereinander, auch wenn rechts eine Bildlaufleiste erscheint. Die
## Überschrift bleibt stehen, die Zeilen scrollen darunter. Ein Baustein: Er liest nur das Zählwerk,
## das ihm `show_tally` gibt.

var _meter_config: DamageMeterConfig = null
var _ui_config: DamageReportUiConfig = null
var _content: GameContent = null
var _tally: DamageMeterTally = null
var _run_ms: float = 0.0
var _sort_column: StringName = &""
var _is_ascending: bool = false
var _expanded: Dictionary[StringName, bool] = {}
var _lines: Array[DamageReportLine] = []
var _header_buttons: Dictionary[StringName, Button] = {}
var _header: HBoxContainer = null
var _rows: VBoxContainer = null
var _empty_label: Label = null


## Werte, Texte und Inhalte (für die Farben der Quellen); einmal, bevor eine Auswertung kommt.
func setup(
	meter_config: DamageMeterConfig, ui_config: DamageReportUiConfig, content: GameContent
) -> void:
	_meter_config = meter_config
	_ui_config = ui_config
	_content = content
	_sort_column = ui_config.default_sort_column
	_header = HBoxContainer.new()
	add_child(_header)
	for column in DamageReportUiConfig.ALL_COLUMNS:
		_header.add_child(_build_header_button(column))
	_empty_label = Label.new()
	_empty_label.theme_type_variation = &"DimLabel"
	_empty_label.text = ui_config.empty_text
	add_child(_empty_label)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.theme_type_variation = &"TightVBox"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)


## Zeigt dieses Zählwerk zur Laufzeit `run_ms`: nach DPS sortiert, alle Quellen zugeklappt.
func show_tally(tally: DamageMeterTally, run_ms: float) -> void:
	_tally = tally
	_run_ms = run_ms
	_sort_column = _ui_config.default_sort_column
	_is_ascending = false
	_expanded.clear()
	_rebuild()


## Sortiert nach dieser Spalte; ist sie es schon, dreht sich die Richtung.
func sort_by(column: StringName) -> void:
	if column == _sort_column:
		_is_ascending = not _is_ascending
	else:
		_sort_column = column
		_is_ascending = column == DamageReportUiConfig.COLUMN_NAME
	_rebuild()


## Klappt die Teile dieser Quelle auf oder zu.
func toggle_expanded(owner_id: StringName) -> void:
	_expanded[owner_id] = not _expanded.get(owner_id, false)
	_rebuild()


func get_sort_column() -> StringName:
	return _sort_column


func is_sorted_ascending() -> bool:
	return _is_ascending


func get_header_button(column: StringName) -> Button:
	return _header_buttons[column]


## Die gezeigten Zeilen von oben nach unten (aufgeklappte Teile unter ihrer Quelle).
func get_lines() -> Array[DamageReportLine]:
	return _lines.duplicate()


func is_showing_empty_hint() -> bool:
	return _empty_label.visible


func _rebuild() -> void:
	for old_row in _rows.get_children():
		_rows.remove_child(old_row)
		old_row.queue_free()
	_lines.clear()
	_update_header_texts()
	var rows := _tally.get_rows(_run_ms)
	_empty_label.visible = rows.is_empty()
	_header.visible = not rows.is_empty()
	var total := _tally.get_total_effective()
	var picks := _tally.get_card_picks()
	for row in _sorted(rows):
		var parts := _tally.get_parts(row.owner_id, _run_ms)
		var can_expand := parts.size() > 1
		_add_line(row, total, can_expand, _stage_text(picks, row.owner_id))
		if not can_expand or not _expanded.get(row.owner_id, false):
			continue
		for part in _sorted(parts):
			_add_line(part, total, false, "")


func _sorted(rows: Array[DamageMeterRow]) -> Array[DamageMeterRow]:
	var sorted: Array[DamageMeterRow] = rows.duplicate()
	sorted.sort_custom(_is_before)
	return sorted


## Nach der Spalte in ihrer Richtung; bei Gleichstand immer nach ID (`sort_custom` ist nicht
## stabil).
func _is_before(first: DamageMeterRow, second: DamageMeterRow) -> bool:
	var order := 0
	if _sort_column == DamageReportUiConfig.COLUMN_NAME:
		order = _name_of(first).naturalnocasecmp_to(_name_of(second))
	else:
		var total := _tally.get_total_effective()
		var first_value := DamageReportColumns.value_of(first, _sort_column, total)
		var second_value := DamageReportColumns.value_of(second, _sort_column, total)
		order = 0 if first_value == second_value else (-1 if first_value < second_value else 1)
	if order != 0:
		return order < 0 if _is_ascending else order > 0
	return (
		String(first.owner_id) + String(first.part_id)
		< String(second.owner_id) + String(second.part_id)
	)


func _name_of(row: DamageMeterRow) -> String:
	if row.is_part():
		return _meter_config.part_names.get(row.part_id, String(row.part_id))
	return _meter_config.owner_names.get(row.owner_id, String(row.owner_id))


## Stufe und Wandlung einer Karten-Fähigkeit („Stufe 2 · Flutwelle“); leer ohne Karte.
func _stage_text(picks: Array[DamageMeterCardPick], owner_id: StringName) -> String:
	var level := DamageMeterCardProgress.get_level(picks, owner_id)
	if level <= 0:
		return ""
	var transformation := DamageMeterCardProgress.get_transformation(picks, owner_id)
	if transformation == null:
		return _ui_config.stage_format.format({"level": str(level)})
	return _ui_config.stage_transformation_format.format(
		{"level": str(level), "transformation": transformation.label}
	)


## Eine Zeile: unter ihr ein Knopf zum Aufklappen (wenn es Teile gibt), darüber die Zellen.
func _add_line(row: DamageMeterRow, total: float, can_expand: bool, stage_text: String) -> void:
	var holder := MarginContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame: Button = null
	if can_expand:
		frame = Button.new()
		frame.theme_type_variation = &"StatRowButton"
		frame.tooltip_text = _ui_config.expand_tooltip
		frame.pressed.connect(toggle_expanded.bind(row.owner_id))
		holder.add_child(frame)
	var cells := HBoxContainer.new()
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(cells)
	var line := DamageReportLine.create(row, frame)
	line.stage_text = stage_text
	cells.add_child(_build_name_cell(row, line, can_expand))
	for column in DamageReportUiConfig.ALL_COLUMNS:
		if column == DamageReportUiConfig.COLUMN_NAME:
			continue
		var cell := _new_label(row.is_part())
		cell.custom_minimum_size.x = _ui_config.column_widths_px[column]
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cell.clip_text = true
		cell.text = DamageReportColumns.text_of(row, column, total, _meter_config, _ui_config)
		cells.add_child(cell)
		line.add_cell(column, cell, cell)
	_rows.add_child(holder)
	_lines.append(line)


## Die Namenszelle: Einzug (Teile), Marker in der Farbe der Quelle, Pfeil zum Aufklappen und der
## Name, darunter Stufe und Wandlung.
func _build_name_cell(row: DamageMeterRow, line: DamageReportLine, can_expand: bool) -> Control:
	var cell := HBoxContainer.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.custom_minimum_size.x = _ui_config.column_widths_px[DamageReportUiConfig.COLUMN_NAME]
	var lead := Control.new()
	lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lead.custom_minimum_size.x = _ui_config.part_indent_px if row.is_part() else 0.0
	cell.add_child(lead)
	if not row.is_part():
		var marker := ColorRect.new()
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.custom_minimum_size.x = _ui_config.marker_width_px
		marker.color = DamageMeterColors.for_owner(row.owner_id, _meter_config, _content)
		cell.add_child(marker)
		var chevron := TextureRect.new()
		chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chevron.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		chevron.texture = (
			_ui_config.expanded_icon
			if _expanded.get(row.owner_id, false)
			else _ui_config.collapsed_icon
		)
		chevron.modulate.a = 1.0 if can_expand else 0.0
		cell.add_child(chevron)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.theme_type_variation = &"TightVBox"
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name_label := _new_label(row.is_part())
	name_label.text = _name_of(row)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(name_label)
	if not line.stage_text.is_empty():
		var stage_label := Label.new()
		stage_label.theme_type_variation = &"HintLabel"
		stage_label.text = line.stage_text
		stage_label.clip_text = true
		stage_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		texts.add_child(stage_label)
	cell.add_child(texts)
	line.add_cell(DamageReportUiConfig.COLUMN_NAME, cell, name_label)
	return cell


func _new_label(is_part: bool) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if is_part:
		label.theme_type_variation = &"DimLabel"
	return label


func _build_header_button(column: StringName) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"SectionToggleButton"
	button.custom_minimum_size.x = _ui_config.column_widths_px[column]
	button.clip_text = true
	button.tooltip_text = _ui_config.column_tooltips[column]
	button.alignment = (
		HORIZONTAL_ALIGNMENT_LEFT
		if column == DamageReportUiConfig.COLUMN_NAME
		else HORIZONTAL_ALIGNMENT_RIGHT
	)
	button.pressed.connect(sort_by.bind(column))
	_header_buttons[column] = button
	return button


## Die Überschriften mit dem Pfeil an der sortierten Spalte.
func _update_header_texts() -> void:
	for column in _header_buttons:
		var text: String = _ui_config.column_texts[column]
		if column == _sort_column:
			var mark := (
				_ui_config.sort_ascending_mark if _is_ascending else _ui_config.sort_descending_mark
			)
			text = "%s %s" % [text, mark]
		_header_buttons[column].text = text
