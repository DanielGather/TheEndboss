class_name DebugLadderWindow
extends Window
## Die Balancing-Leiter (PRD Balancing-Leiter 10): je Referenzfigur ihre Stärke, der Zuwachs über
## die Grundwerte, die Aufteilung nach Quelle und die Bewertung gegen jede Dungeon- und Boss-Stufe,
## farbig wie im Dungeon. Darunter die Budget-Prüfung. Nur im Debug-Build (Regel 10). Die Rechnung
## steht in `LadderRow` und `PowerBudget`; das Fenster zeigt das Ergebnis.
##
## Aufgebaut wird die Oberfläche im Code aus Containern: Das Fenster ist ein Werkzeug, keine
## Spielszene.

var _content: GameContent
var _ui: BalancingUiConfig
var _dungeon_ui: DungeonUiConfig
var _tree: Tree
var _budget_label: Label
var _rows: Array[LadderRow] = []


## Baut das Fenster für diese Inhalte. `dungeon_ui` liefert Wörter und Farben der Bewertung.
func setup(content: GameContent, dungeon_ui: DungeonUiConfig) -> void:
	_content = content
	_ui = content.dungeon.balancing_ui
	_dungeon_ui = dungeon_ui
	title = _ui.ladder_window_title
	close_requested.connect(hide)
	_build_ui()
	refresh()


## Rechnet Tabelle und Budget neu (die Configs können sich im Editor geändert haben).
func refresh() -> void:
	_rows = LadderRow.build_all(_content)
	_fill_tree()
	var problems := PowerBudget.check(_content)
	_budget_label.text = (
		_ui.ladder_budget_ok_text
		if problems.is_empty()
		else _ui.ladder_budget_problem_format.format({"problems": " ".join(problems)})
	)
	var budget_rating := (
		RecommendedPower.Rating.FAIR if problems.is_empty() else RecommendedPower.Rating.VERY_HARD
	)
	_budget_label.add_theme_color_override(
		&"font_color", _dungeon_ui.get_rating_color(budget_rating)
	)


## Die Zeilen der Tabelle, wie sie gerade zu sehen sind.
func get_rows() -> Array[LadderRow]:
	return _rows


## Die Tabelle (für Tests).
func get_tree_control() -> Tree:
	return _tree


## Die Zeile der Budget-Prüfung.
func get_budget_text() -> String:
	return _budget_label.text


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	_tree = Tree.new()
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.hide_root = true
	_tree.column_titles_visible = true
	column.add_child(_tree)
	_budget_label = Label.new()
	_budget_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_budget_label)


## Spalten: Figur, Stärke, Zuwachs, je Quelle der Anteil, dann je Inhalt eine.
func _fill_tree() -> void:
	_tree.clear()
	var headers: Array[String] = [
		_ui.ladder_column_figure, _ui.ladder_column_power, _ui.ladder_column_growth
	]
	for source_name in _ui.ladder_source_names:
		headers.append(_ui.ladder_column_share_format.format({"source": source_name}))
	var fixed_columns := headers.size()
	if not _rows.is_empty():
		for cell in _rows[0].cells:
			headers.append(cell.content_name)
	_tree.columns = headers.size()
	for column_index in headers.size():
		_tree.set_column_title(column_index, headers[column_index])
	var root := _tree.create_item()
	for row in _rows:
		var item := _tree.create_item(root)
		item.set_text(0, row.figure.display_name)
		item.set_text(1, GermanNumberFormat.format_whole_number(row.power))
		item.set_text(2, "x" + _ui.format_number(row.breakdown.get_growth_factor()))
		for source: PowerBreakdown.Source in PowerBreakdown.Source.values():
			item.set_text(3 + source, _ui.format_number(row.breakdown.get_share(source) * 100.0))
		for cell_index in row.cells.size():
			_fill_cell(item, fixed_columns + cell_index, row.cells[cell_index])


func _fill_cell(item: TreeItem, column_index: int, cell: LadderCell) -> void:
	(
		item
		. set_text(
			column_index,
			(
				_ui
				. ladder_cell_format
				. format(
					{
						"rating": _dungeon_ui.get_rating_text(cell.rating),
						"ratio": _ui.format_number(cell.ratio),
					}
				)
			)
		)
	)
	item.set_custom_color(column_index, _dungeon_ui.get_rating_color(cell.rating))
	item.set_tooltip_text(
		column_index,
		_ui.ladder_cell_tooltip_format.format(
			{"target": GermanNumberFormat.format_whole_number(cell.target_power)}
		)
	)
