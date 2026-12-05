class_name MasteryGlyph
extends Container
## Der Talentbaum (PRD Feuerball-Talentbaum 8.2): oben der Startknoten (die Fähigkeit), darunter
## ein Knopf je Option (`MasteryNodeButton`) und die leeren Plätze für künftige Talente, an den
## Stellen aus dem `MasteryGlyphLayout`. Pfeile laufen von oben nach unten; links steht je Rang
## seine Schwelle. Zwischen zwei gewählten Knoten leuchtet der Pfeil. Kennt den `GameState` nicht:
## Der Talente-Screen gibt Baum und Fortschritt (`show_tree`) und hört auf `node_selected`.

## Ein Knoten wurde angeklickt.
signal node_selected(rank_index: int, option_index: int)
## Ein Knoten wurde mit Rechtsklick abgewählt.
signal node_deselected(rank_index: int, option_index: int)

## In welches Element eine Wechsel-Rune den Zauber umwandelt (`NONE` = keins) und die Namen der
## Elemente: Talente, die so nicht wirken, sind grau und sagen es im Tooltip (`TalentElementHint`).
var converted_element: Element.Kind = Element.Kind.NONE
var elements: ElementConfig = null

var _tree: AbilityMasteryTreeDef = null
var _config: MasteryUiConfig = null
var _buttons: Array[MasteryNodeButton] = []


## Zeigt den Baum mit dem Entwurf `progress`; was von `saved` abweicht, gilt als noch nicht
## bestätigt. `selected` (Rang, Option) ist der Knoten im Detailbereich,
## (-1, -1) = keiner.
func show_tree(
	tree: AbilityMasteryTreeDef,
	progress: AbilityMasteryProgress,
	saved: AbilityMasteryProgress,
	config: MasteryUiConfig,
	selected: Vector2i
) -> void:
	_config = config.with_tree_colors(tree.glyph_layout)
	if tree != _tree:
		_tree = tree
		_build_buttons()
	for button in _buttons:
		var rank := tree.ranks[button.rank_index]
		var button_state := MasteryCalc.get_node_state(
			progress, tree, button.rank_index, button.option_index
		)
		button.is_pending = (
			button_state == MasteryCalc.NodeState.CHOSEN
			and MasteryCalc.is_rank_changed(saved, progress, button.rank_index)
		)
		var node := rank.options[button.option_index]
		button.show_node(
			node,
			button_state,
			describe_lock(tree, button.rank_index, button.option_index, button_state, config),
			_config,
			selected == Vector2i(button.rank_index, button.option_index),
			TalentElementHint.describe(node, converted_element, elements, config)
		)
	update_minimum_size()
	queue_sort()
	queue_redraw()


## Warum der Knoten gesperrt ist (Kill-Schwelle oder fehlender Weg); leer, wenn er es nicht ist.
static func describe_lock(
	tree: AbilityMasteryTreeDef,
	rank_index: int,
	option_index: int,
	state: MasteryCalc.NodeState,
	config: MasteryUiConfig
) -> String:
	var rank := tree.ranks[rank_index]
	match state:
		MasteryCalc.NodeState.LOCKED:
			var threshold := GermanNumberFormat.format_whole_number(rank.required_kills)
			return config.locked_format.format({"kills": threshold})
		MasteryCalc.NodeState.UNREACHABLE:
			var names: PackedStringArray = []
			for node in tree.ranks[rank_index - 1].options:
				if rank.options[option_index].required_node_ids.has(node.id):
					names.append(node.display_name)
			return config.unreachable_format.format({"names": config.names_separator.join(names)})
	return ""


## Die Knöpfe in der Reihenfolge der Ränge und Optionen.
func get_buttons() -> Array[MasteryNodeButton]:
	return _buttons.duplicate()


func _get_minimum_size() -> Vector2:
	return _config.glyph_min_size if _config != null else Vector2.ZERO


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	for button in _buttons:
		var button_size := button.get_combined_minimum_size()
		fit_child_in_rect(
			button,
			Rect2(
				_center_of(button.rank_index, button.option_index) - button_size / 2.0, button_size
			)
		)


func _get_tooltip(at_position: Vector2) -> String:
	if _tree == null:
		return ""
	for slot_position in _tree.glyph_layout.placeholder_positions:
		if at_position.distance_to(slot_position * size) <= _config.empty_slot_size_px / 2.0:
			return _config.empty_slot_text
	return ""


func _draw() -> void:
	if _tree == null:
		return
	var background := _tree.glyph_layout.background_texture
	if background != null:
		draw_texture_rect(background, Rect2(Vector2.ZERO, size), false)
	_draw_connections()
	_draw_root()
	for slot_position in _tree.glyph_layout.placeholder_positions:
		var center := slot_position * size
		var radius := _config.empty_slot_size_px / 2.0
		draw_circle(center, radius, _config.node_background_color, true, -1.0, true)
		draw_circle(center, radius, _config.empty_slot_color, false, 2.0, true)
	_draw_rank_labels()


## Die Pfeile des Layouts und die der Voraussetzungen; leuchtende zuletzt, damit sie oben liegen.
func _draw_connections() -> void:
	var centers := _tree.glyph_layout.get_all_positions()
	var active_connections: Array[Vector2i] = []
	for connection in _get_connections():
		if _is_chosen(connection.x) and _is_chosen(connection.y):
			active_connections.append(connection)
			continue
		var is_open := _is_chosen(connection.x) and _is_available(connection.y)
		var color := _config.line_open_color if is_open else _config.line_color
		_draw_arrow(centers[connection.x], centers[connection.y], connection, color)
	for connection in active_connections:
		_draw_arrow(
			centers[connection.x], centers[connection.y], connection, _config.line_active_color
		)


## Die Pfeile des Layouts, dazu einer je Voraussetzung (Nummern wie im Layout).
func _get_connections() -> Array[Vector2i]:
	var connections := _tree.glyph_layout.connections.duplicate()
	for target_index in _buttons.size():
		for source_index in _buttons.size():
			if _node_of(target_index).required_node_ids.has(_node_of(source_index).id):
				connections.append(Vector2i(source_index + 1, target_index + 1))
	return connections


## Der Knoten dieses Knopfs.
func _node_of(button_index: int) -> MasteryNodeDef:
	var button := _buttons[button_index]
	return _tree.ranks[button.rank_index].options[button.option_index]


## Ein Pfeil vom Rand des einen zum Rand des anderen Knotens.
func _draw_arrow(
	from_position: Vector2, to_position: Vector2, connection: Vector2i, color: Color
) -> void:
	var from_center := from_position * size
	var to_center := to_position * size
	var direction := from_center.direction_to(to_center)
	var start := from_center + direction * _rim_distance(connection.x, direction)
	var tip := to_center - direction * _rim_distance(connection.y, direction)
	var arrow_base := tip - direction * _config.arrow_size_px
	var side := direction.orthogonal() * _config.arrow_size_px / 2.0
	draw_line(start, arrow_base, color, _config.line_width_px, true)
	draw_colored_polygon(PackedVector2Array([tip, arrow_base + side, arrow_base - side]), color)


## So weit von der Mitte eines Knotens beginnt oder endet eine Linie in dieser Richtung.
func _rim_distance(node_index: int, direction: Vector2) -> float:
	if node_index > _buttons.size():
		return _config.empty_slot_size_px / 2.0 + _config.line_gap_px
	var radius := _config.node_size_px / 2.0
	if node_index > 0:
		if _node_of(node_index - 1).shape == MasteryNodeDef.Shape.SQUARE:
			radius /= maxf(absf(direction.x), absf(direction.y))
	return radius + _config.line_gap_px


func _draw_root() -> void:
	var center := _tree.glyph_layout.root_position * size
	var radius := _config.node_size_px / 2.0
	draw_circle(center, radius, _config.node_background_color, true, -1.0, true)
	draw_circle(center, radius, _config.chosen_color, false, _config.node_border_px, true)
	if _tree.icon_texture == null:
		return
	var icon_rect := Rect2(center, Vector2.ZERO).grow(radius - _config.node_icon_margin_px)
	draw_texture_rect(_tree.icon_texture, icon_rect, false)


## Links neben jedem Rang seine Nummer und darunter die Schwelle.
func _draw_rank_labels() -> void:
	var font := get_theme_default_font()
	var font_size := _config.rank_label_font_size
	for rank_index in _tree.ranks.size():
		var threshold := GermanNumberFormat.format_whole_number(
			_tree.ranks[rank_index].required_kills
		)
		var lines: Array[String] = [
			_config.rank_label_format.format({"rank": rank_index + 1}),
			_config.locked_format.format({"kills": threshold}),
		]
		var baseline := Vector2(_config.rank_label_track_padding_px, _center_of(rank_index, 0).y)
		_draw_rank_track(font, font_size, lines, baseline)
		for line in lines:
			draw_string(
				font,
				baseline,
				line,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				font_size,
				_config.rank_label_color
			)
			baseline.y += font.get_height(font_size)


## Die abgedunkelte Spur unter den Zeilen einer Rang-Beschriftung (PRD GUI-Untermenüs P3).
func _draw_rank_track(font: Font, font_size: int, lines: Array[String], baseline: Vector2) -> void:
	var width := 0.0
	for line in lines:
		width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var top_left := baseline - Vector2(0.0, font.get_ascent(font_size))
	var track := Rect2(top_left, Vector2(width, font.get_height(font_size) * lines.size()))
	draw_rect(track.grow(_config.rank_label_track_padding_px), _config.rank_label_track_color)


## Gilt der Knoten mit dieser Nummer (siehe `MasteryGlyphLayout`) als gewählt? Der Startknoten
## immer.
func _is_chosen(node_index: int) -> bool:
	return node_index == 0 or _has_state(node_index, MasteryCalc.NodeState.CHOSEN)


func _is_available(node_index: int) -> bool:
	return _has_state(node_index, MasteryCalc.NodeState.AVAILABLE)


func _has_state(node_index: int, state: MasteryCalc.NodeState) -> bool:
	if node_index < 1 or node_index > _buttons.size():
		return false
	return _buttons[node_index - 1].state == state


func _build_buttons() -> void:
	for button in _buttons:
		remove_child(button)
		button.queue_free()
	_buttons.clear()
	for rank_index in _tree.ranks.size():
		for option_index in _tree.ranks[rank_index].options.size():
			var button := MasteryNodeButton.new()
			button.rank_index = rank_index
			button.option_index = option_index
			button.theme_type_variation = &"SecondaryButton"
			button.pressed.connect(node_selected.emit.bind(rank_index, option_index))
			button.deselect_requested.connect(node_deselected.emit.bind(rank_index, option_index))
			add_child(button)
			_buttons.append(button)


## Die Mitte eines Knotens in Pixeln der Glyphe.
func _center_of(rank_index: int, option_index: int) -> Vector2:
	return _tree.glyph_layout.positions[rank_index][option_index] * size
