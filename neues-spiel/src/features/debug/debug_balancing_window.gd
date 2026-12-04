class_name DebugBalancingWindow
extends Window
## Die Balancing-Vorschau (PRD_Dungeon_Skalierung 14.5): eine Tabelle über einen Bereich von Stufen
## für einen Dungeon und einen Gegner, mit den Werten des aktuellen Charakters. Ein Zeigen auf
## Leben, Schaden oder Tempo nennt Stufen- und Zeitfaktor und die Ebene der Hierarchie, die sie
## gesetzt hat. "Als CSV exportieren" schreibt dieselbe Tabelle in den Benutzerordner. Nur im
## Debug-Build (Regel 10). Die Rechnung steht in `BalancingPreview`, der Text der CSV in
## `BalancingCsv`; dieses Fenster liest die Eingaben und zeigt das Ergebnis.
##
## Aufgebaut wird die Oberfläche im Code aus Containern: Das Fenster ist ein Werkzeug, keine
## Spielszene.

## Der Adapter, der die CSV schreibt (ein Test nimmt einen mit eigenem Ordner).
var exporter: BalancingCsvExporter = BalancingCsvExporter.new()

var _content: DungeonContent
var _ui: BalancingUiConfig
var _dungeon_ui: DungeonUiConfig
var _dungeon_select: OptionButton
var _enemy_select: OptionButton
var _from_tier_box: SpinBox
var _to_tier_box: SpinBox
var _minute_box: SpinBox
var _tree: Tree
var _message_label: Label
var _rows: Array[BalancingRow] = []


## Ist die Vorschau verfügbar? Nur im Debug-Build.
static func is_available(is_debug_build: bool = OS.is_debug_build()) -> bool:
	return is_debug_build


## Baut das Fenster für diese Inhalte. `dungeon_ui` liefert die Wörter der Bewertung.
func setup(content: DungeonContent, dungeon_ui: DungeonUiConfig) -> void:
	_content = content
	_ui = content.balancing_ui
	_dungeon_ui = dungeon_ui
	title = _ui.window_title
	close_requested.connect(hide)
	_build_ui()
	_refresh()


## Die Zeilen der Tabelle, wie sie gerade zu sehen sind.
func get_rows() -> Array[BalancingRow]:
	return _rows


## Die Tabelle (für Tests).
func get_tree_control() -> Tree:
	return _tree


## Die Meldung unter der Tabelle.
func get_message() -> String:
	return _message_label.text


## Schreibt die Tabelle als CSV und meldet den Pfad.
func export_csv() -> Outcome:
	var csv_text := BalancingCsv.build(_rows, _ui, _dungeon_ui)
	var outcome := exporter.write(_ui.csv_file_name, csv_text)
	if outcome.is_ok:
		_message_label.text = _ui.export_done_format.format(
			{"path": exporter.get_global_path(_ui.csv_file_name)}
		)
	else:
		_message_label.text = outcome.message
	return outcome


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)

	var controls := HBoxContainer.new()
	column.add_child(controls)
	_dungeon_select = _add_select(controls, _ui.dungeon_label)
	_enemy_select = _add_select(controls, _ui.enemy_label)
	_from_tier_box = _add_spin_box(
		controls, _ui.from_tier_label, 1.0, _ui.max_selectable_tier, _ui.default_from_tier
	)
	_to_tier_box = _add_spin_box(
		controls, _ui.to_tier_label, 1.0, _ui.max_selectable_tier, _ui.default_to_tier
	)
	_minute_box = _add_spin_box(
		controls, _ui.minute_label, 0.0, _ui.max_selectable_minute, _ui.default_minute
	)
	_minute_box.step = 0.5
	for dungeon in _content.get_dungeons_sorted():
		_dungeon_select.add_item(dungeon.display_name)
	for enemy_def in _content.enemies:
		_enemy_select.add_item(enemy_def.display_name)
	for control: Control in [_dungeon_select, _enemy_select]:
		(control as OptionButton).item_selected.connect(_on_input_changed)
	for spin_box: SpinBox in [_from_tier_box, _to_tier_box, _minute_box]:
		spin_box.value_changed.connect(_on_input_changed)

	_tree = Tree.new()
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.hide_root = true
	_tree.column_titles_visible = true
	column.add_child(_tree)

	var export_button := Button.new()
	export_button.text = _ui.export_button
	export_button.pressed.connect(export_csv)
	column.add_child(export_button)
	_message_label = Label.new()
	column.add_child(_message_label)


func _add_select(parent: Control, label_text: String) -> OptionButton:
	var label := Label.new()
	label.text = label_text
	parent.add_child(label)
	var select := OptionButton.new()
	parent.add_child(select)
	return select


func _add_spin_box(
	parent: Control, label_text: String, min_value: float, max_value: float, value: float
) -> SpinBox:
	var label := Label.new()
	label.text = label_text
	parent.add_child(label)
	var spin_box := SpinBox.new()
	spin_box.min_value = min_value
	spin_box.max_value = max_value
	spin_box.value = value
	parent.add_child(spin_box)
	return spin_box


func _on_input_changed(_new_value: Variant) -> void:
	_refresh()


## Rechnet die Tabelle neu und füllt sie.
func _refresh() -> void:
	var dungeon := _content.get_dungeons_sorted()[_dungeon_select.selected]
	var enemy_def := _content.enemies[_enemy_select.selected]
	var reference_stats := CharacterStats.compute_final_stats([], {}, GameState.game_content)
	_rows = BalancingPreview.build_rows(
		_content,
		dungeon,
		enemy_def.id,
		roundi(_from_tier_box.value),
		roundi(_to_tier_box.value),
		_minute_box.value,
		DungeonStatCalc.compute_dungeon_stats(
			GameState.get_measured_final_stats(),
			GameState.game_content,
			dungeon,
			roundi(_from_tier_box.value)
		),
		reference_stats,
		GameState.game_content.character_config,
		GameState.get_mastery_nodes(AbilityHit.SOURCE_FIREBALL),
		GameState.get_allocated_passive_node_list()
	)
	_fill_tree()


func _fill_tree() -> void:
	_tree.clear()
	var headers := BalancingRow.get_headers(_ui)
	_tree.columns = headers.size()
	for column_index in headers.size():
		_tree.set_column_title(column_index, headers[column_index])
	var root := _tree.create_item()
	for row in _rows:
		var item := _tree.create_item(root)
		var cells := row.to_cells(_ui, _dungeon_ui)
		for column_index in cells.size():
			item.set_text(column_index, cells[column_index])
		# Spalten 1 bis 3: Leben, Schaden, Tempo (Herkunft der Faktoren im Tooltip).
		item.set_tooltip_text(1, row.hp_tooltip)
		item.set_tooltip_text(2, row.damage_tooltip)
		item.set_tooltip_text(3, row.speed_tooltip)
