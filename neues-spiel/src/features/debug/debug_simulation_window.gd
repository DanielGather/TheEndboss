class_name DebugSimulationWindow
extends Window
## Die Balancing-Simulation (PRD Balancing-Simulation 3): je Referenzfigur und je Dungeon- und
## Boss-Stufe die Erfolgsquote aus vielen simulierten Durchläufen, farbig wie die Bewertung im
## Dungeon; bei Bossen dazu der Median der Kampfdauer und des Restlebens bei Sieg, im Dungeon der
## Median der erreichten Zeit bei Niederlage. Der Tooltip einer Zelle zeigt die ganze Auswertung.
## Nur im Debug-Build (Regel 10).
##
## Gerechnet wird auf Knopfdruck im Hintergrund (`SimulationBatch`): eine Zelle (Knopf oder
## Doppelklick) oder alles; ein Balken zeigt den Fortschritt, die Knöpfe sperren sich, bis die
## Rechnung fertig oder abgebrochen ist. Ergebnisse bleiben, bis das Spiel endet. Die Rechnung
## steht in der Domain (`SimulationColumn`, `BossSimulationRunner`, `DungeonSimulationRunner`,
## `SimulationSummary`); das Fenster startet sie und zeigt das Ergebnis.
##
## Aufgebaut wird die Oberfläche im Code aus Containern: Das Fenster ist ein Werkzeug, keine
## Spielszene.

## Abstand links und rechts vom Text einer Spalte (Pixel).
const COLUMN_PADDING_PX: int = 24

var _content: GameContent
var _ui: SimulationUiConfig
var _dungeon_ui: DungeonUiConfig
var _figures: Array[ReferenceCharacterDef] = []
var _fighters: Array[SimulatedFighter] = []
var _columns: Array[SimulationColumn] = []
var _summaries: Dictionary[Vector2i, SimulationSummary] = {}
var _running_cells: Array[Vector2i] = []
var _batch: SimulationBatch = null
var _batch_started_ms: int = 0
var _items: Array[TreeItem] = []
var _tree: Tree
var _run_all_button: Button
var _run_cell_button: Button
var _cancel_button: Button
var _progress: ProgressBar
var _status_label: Label


## Baut das Fenster für diese Inhalte. `dungeon_ui` liefert die Farben der Bewertung.
func setup(content: GameContent, ui: SimulationUiConfig, dungeon_ui: DungeonUiConfig) -> void:
	_content = content
	_ui = ui
	_dungeon_ui = dungeon_ui
	title = _ui.window_title
	close_requested.connect(hide)
	_figures.assign(content.balancing.reference_characters)
	for figure in _figures:
		_fighters.append(SimulatedFighter.from_figure(figure, content))
	_columns = SimulationColumn.build_all(content)
	_build_ui()
	_fill_tree()
	_show_idle()


func _process(_delta: float) -> void:
	if _batch != null:
		poll()


## Beim Schließen läuft keine Rechnung weiter.
func _exit_tree() -> void:
	if _batch != null:
		_batch.cancel()
		_batch.wait()
		_batch = null


## Rechnet alle Zellen der Tabelle.
func run_all() -> void:
	var cells: Array[Vector2i] = []
	for row in _figures.size():
		for column_index in _columns.size():
			cells.append(Vector2i(row, column_index))
	_start(cells)


## Rechnet die gewählte Zelle (nichts, wenn keine Ergebnis-Zelle gewählt ist).
func run_selected_cell() -> void:
	var cell := _get_selected_cell()
	if cell.x >= 0:
		_start([cell] as Array[Vector2i])


## Bricht die laufende Rechnung ab; fertige Zellen bleiben stehen.
func cancel() -> void:
	if _batch != null:
		_batch.cancel()


## Läuft gerade eine Rechnung?
func is_running() -> bool:
	return _batch != null


## Übernimmt fertige Zellen und den Fortschritt; beendet die Rechnung, wenn alles fertig ist.
## Läuft je Bild (`_process`); ein Test ruft es nach `wait_for_batch` selbst.
func poll() -> void:
	if _batch == null:
		return
	for finished_cell in _batch.take_finished_cells():
		var cell := Vector2i(finished_cell.row, finished_cell.column_index)
		_summaries[cell] = SimulationSummary.from_results(finished_cell.results)
		_running_cells.erase(cell)
		_fill_cell(cell)
	var done := _batch.get_done_runs()
	_progress.value = done
	_status_label.text = (
		_ui
		. progress_format
		. format(
			{
				"done": GermanNumberFormat.format_whole_number(done),
				"total": GermanNumberFormat.format_whole_number(_batch.get_total_runs()),
			}
		)
	)
	if _batch.is_finished():
		_finish_batch()


## Wartet, bis die laufende Rechnung fertig ist (für Tests; das Fenster selbst wartet nie).
func wait_for_batch() -> void:
	if _batch != null:
		_batch.wait()


## Die Tabelle (für Tests).
func get_tree_control() -> Tree:
	return _tree


## Der Stand unter den Knöpfen.
func get_status_text() -> String:
	return _status_label.text


## Die Auswertung einer Zelle (`Vector2i(Zeile, Spalte ohne die Figur)`), oder `null`.
func get_summary(cell: Vector2i) -> SimulationSummary:
	return _summaries.get(cell)


## Die Spalten der Tabelle ohne die erste (Figur).
func get_columns() -> Array[SimulationColumn]:
	return _columns


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	_run_all_button = _add_button(buttons, _ui.run_all_button, run_all)
	_run_cell_button = _add_button(buttons, _ui.run_cell_button, run_selected_cell)
	_cancel_button = _add_button(buttons, _ui.cancel_button, cancel)
	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buttons.add_child(_status_label)
	_progress = ProgressBar.new()
	_progress.show_percentage = true
	column.add_child(_progress)
	_tree = Tree.new()
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.hide_root = true
	_tree.column_titles_visible = true
	_tree.select_mode = Tree.SELECT_SINGLE
	_tree.cell_selected.connect(_update_buttons)
	_tree.item_activated.connect(run_selected_cell)
	column.add_child(_tree)
	var assumptions_label := Label.new()
	assumptions_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var assumptions := _content.simulation
	assumptions_label.text = (
		_ui
		. assumptions_format
		. format(
			{
				"step": GermanNumberFormat.format_whole_number(assumptions.time_step_ms),
				"limit": ElapsedTimeFormat.format_elapsed(assumptions.time_limit_s),
			}
		)
	)
	column.add_child(assumptions_label)


func _add_button(parent: Container, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button


## Zeilen: die Figuren; Spalten: Figur, dann je Dungeon- und Boss-Stufe eine.
func _fill_tree() -> void:
	_tree.clear()
	_tree.columns = 1 + _columns.size()
	var figure_names: Array[String] = [_ui.column_figure]
	for figure in _figures:
		figure_names.append(figure.display_name)
	_set_column(0, figure_names, _tree.get_theme_constant(&"item_margin"))
	for column_index in _columns.size():
		var column := _columns[column_index]
		_set_column(1 + column_index, [column.display_name, _widest_cell_text(column)])
	var root := _tree.create_item()
	_items.clear()
	for row in _figures.size():
		var item := _tree.create_item(root)
		item.set_text(0, _figures[row].display_name)
		item.set_selectable(0, false)
		_items.append(item)
		for column_index in _columns.size():
			_fill_cell(Vector2i(row, column_index))


## Titel (der erste der `texts`) und feste Breite einer Spalte: so breit wie ihr breitester Text
## (dazu `indent_px`, die Einrückung der Zeilen), die Tabelle scrollt dann waagerecht, statt Namen
## und Zahlen abzuschneiden.
func _set_column(tree_column: int, texts: Array[String], indent_px: int = 0) -> void:
	_tree.set_column_title(tree_column, texts[0])
	_tree.set_column_expand(tree_column, false)
	var font := _tree.get_theme_font(&"font")
	var font_size := _tree.get_theme_font_size(&"font_size")
	var width := 0.0
	for text in texts:
		width = maxf(width, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	_tree.set_column_custom_minimum_width(tree_column, ceili(width) + indent_px + COLUMN_PADDING_PX)


## Der breiteste Text, den eine Zelle dieser Spalte zeigen kann.
func _widest_cell_text(column: SimulationColumn) -> String:
	var widest := SimulationSummary.new()
	widest.success_rate = 1.0
	widest.median_fight_time_s = 599.0
	widest.median_remaining_hp_at_victory = 1.0
	if column.kind == SimulationColumn.Kind.DUNGEON:
		widest.success_rate = 0.99
		widest.median_time_at_defeat_s = 599.0
	return _format_cell(widest, column)


func _start(cells: Array[Vector2i]) -> void:
	if _batch != null or cells.is_empty():
		return
	var batch_cells: Array[SimulationBatch.Cell] = []
	for cell in cells:
		var column := _columns[cell.y]
		batch_cells.append(
			SimulationBatch.Cell.create(
				cell.x,
				cell.y,
				column,
				_fighters[cell.x],
				column.get_runs_per_cell(_content.simulation)
			)
		)
		_running_cells.append(cell)
		_fill_cell(cell)
	_batch_started_ms = Time.get_ticks_msec()
	_batch = SimulationBatch.start(_content, batch_cells)
	_progress.max_value = _batch.get_total_runs()
	_progress.value = 0
	_update_buttons()
	poll()


func _finish_batch() -> void:
	var was_cancelled := _batch.is_cancelled()
	var total := _batch.get_total_runs()
	_batch.wait()
	_batch = null
	var unfinished := _running_cells.duplicate()
	_running_cells.clear()
	for cell: Vector2i in unfinished:
		_fill_cell(cell)
	_update_buttons()
	if was_cancelled:
		_status_label.text = _ui.cancelled_text
		return
	var seconds := (Time.get_ticks_msec() - _batch_started_ms) / 1000.0
	_status_label.text = (
		_ui
		. done_format
		. format(
			{
				"total": GermanNumberFormat.format_whole_number(total),
				"seconds": GermanNumberFormat.format_whole_number(seconds),
			}
		)
	)


func _show_idle() -> void:
	var assumptions := _content.simulation
	_status_label.text = (
		_ui
		. idle_format
		. format(
			{
				"boss_runs": GermanNumberFormat.format_whole_number(assumptions.runs_per_cell),
				"dungeon_runs":
				GermanNumberFormat.format_whole_number(assumptions.dungeon_runs_per_cell),
			}
		)
	)
	_progress.value = 0
	_update_buttons()


## Knöpfe nach dem Stand: Während einer Rechnung nur Abbrechen; „Zelle berechnen“ nur mit einer
## gewählten Ergebnis-Zelle.
func _update_buttons() -> void:
	var running := _batch != null
	_run_all_button.disabled = running
	_run_cell_button.disabled = running or _get_selected_cell().x < 0
	_cancel_button.disabled = not running


## Die gewählte Zelle als `Vector2i(Zeile, Spalte ohne die Figur)`, oder (-1, -1).
func _get_selected_cell() -> Vector2i:
	var item := _tree.get_selected()
	var tree_column := _tree.get_selected_column()
	if item == null or tree_column < 1:
		return Vector2i(-1, -1)
	return Vector2i(_items.find(item), tree_column - 1)


## Zeigt eine Zelle: läuft, ohne Ergebnis oder mit ihrer Auswertung in der Farbe ihrer Bewertung.
func _fill_cell(cell: Vector2i) -> void:
	var item := _items[cell.x]
	var tree_column := 1 + cell.y
	var summary: SimulationSummary = _summaries.get(cell)
	item.set_tooltip_text(tree_column, "")
	item.clear_custom_color(tree_column)
	if _running_cells.has(cell):
		item.set_text(tree_column, _ui.running_cell)
		return
	if summary == null or summary.run_count == 0:
		item.set_text(tree_column, _ui.empty_cell)
		return
	item.set_text(tree_column, _format_cell(summary, _columns[cell.y]))
	item.set_custom_color(
		tree_column, _dungeon_ui.get_rating_color(_ui.get_rating(summary.success_rate))
	)
	item.set_tooltip_text(tree_column, _format_tooltip(summary, cell))


func _format_cell(summary: SimulationSummary, column: SimulationColumn) -> String:
	var rate := _percent(summary.success_rate)
	if column.kind == SimulationColumn.Kind.BOSS:
		return (
			_ui
			. boss_cell_format
			. format(
				{
					"rate": rate,
					"time": ElapsedTimeFormat.format_elapsed(summary.median_fight_time_s),
					"hp": _percent(summary.median_remaining_hp_at_victory),
				}
			)
		)
	if summary.success_rate >= 1.0:
		return _ui.dungeon_cleared_cell_format.format({"rate": rate})
	return _ui.dungeon_cell_format.format(
		{"rate": rate, "defeat": ElapsedTimeFormat.format_elapsed(summary.median_time_at_defeat_s)}
	)


func _format_tooltip(summary: SimulationSummary, cell: Vector2i) -> String:
	var mechanic_lines: Array[String] = []
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		var hits: float = summary.mean_hits_taken.get(kind, 0.0)
		var dodges: float = summary.mean_dodges.get(kind, 0.0)
		if hits > 0.0 or dodges > 0.0:
			(
				mechanic_lines
				. append(
					(
						_ui
						. mechanic_line_format
						. format(
							{
								"mechanic": _ui.get_mechanic_name(kind),
								"hits": _decimal(hits),
								"dodges": _decimal(dodges),
							}
						)
					)
				)
			)
	return (
		_ui
		. cell_tooltip_format
		. format(
			{
				"content": _columns[cell.y].display_name,
				"figure": _figures[cell.x].display_name,
				"rate": _percent(summary.success_rate),
				"runs": GermanNumberFormat.format_whole_number(summary.run_count),
				"median": ElapsedTimeFormat.format_elapsed(summary.median_fight_time_s),
				"p10": ElapsedTimeFormat.format_elapsed(summary.fight_time_p10_s),
				"p90": ElapsedTimeFormat.format_elapsed(summary.fight_time_p90_s),
				"hp": _percent(summary.median_remaining_hp_at_victory),
				"defeat": ElapsedTimeFormat.format_elapsed(summary.median_time_at_defeat_s),
				"timeouts": _percent(summary.timeout_rate),
				"misses": _decimal(summary.mean_misses),
				"hits": "\n".join(mechanic_lines),
			}
		)
	)


## Ein Anteil (0 bis 1) als ganze Prozent.
func _percent(share: float) -> String:
	return str(roundi(share * 100.0))


## Eine Zahl mit einer Nachkommastelle und Komma.
func _decimal(number: float) -> String:
	return ("%.1f" % number).replace(".", ",")
