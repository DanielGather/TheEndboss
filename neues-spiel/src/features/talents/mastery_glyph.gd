class_name MasteryGlyph
extends Container
## Der Talentbaum als Glyphe (PRD Feuerball-Talentbaum 8.2): ein Knopf je Option
## (`MasteryNodeButton`), an der Stelle aus dem `MasteryGlyphLayout` (Anteile der Fläche, damit die
## Glyphe mit dem Fenster wächst), Linien von jedem Knoten eines Rangs zu jedem des nächsten.
## Zwischen zwei gewählten Knoten leuchtet die Linie. Ohne Hintergrundbild nur Linien und Knoten.
## Kennt den `GameState` nicht: Der Talente-Screen gibt Baum und Fortschritt (`show_tree`) und hört
## auf `node_selected`.

## Ein Knoten wurde angeklickt.
signal node_selected(rank_index: int, option_index: int)

var _tree: AbilityMasteryTreeDef = null
var _config: MasteryUiConfig = null
var _buttons: Array[MasteryNodeButton] = []


## Zeigt den Baum mit dem Fortschritt; `selected` (Rang, Option) ist der Knoten im Detailbereich,
## (-1, -1) = keiner.
func show_tree(
	tree: AbilityMasteryTreeDef,
	progress: AbilityMasteryProgress,
	config: MasteryUiConfig,
	selected: Vector2i
) -> void:
	_config = config
	if tree != _tree:
		_tree = tree
		_build_buttons()
	for button in _buttons:
		var rank := tree.ranks[button.rank_index]
		button.show_node(
			rank.options[button.option_index],
			MasteryCalc.get_node_state(progress, tree, button.rank_index, button.option_index),
			rank.required_kills,
			config,
			selected == Vector2i(button.rank_index, button.option_index)
		)
	update_minimum_size()
	queue_sort()
	queue_redraw()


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


func _draw() -> void:
	if _tree == null:
		return
	var background := _tree.glyph_layout.background_texture
	if background != null:
		draw_texture_rect(background, Rect2(Vector2.ZERO, size), false)
	for rank_index in range(1, _tree.ranks.size()):
		for lower in _buttons_of_rank(rank_index - 1):
			for upper in _buttons_of_rank(rank_index):
				var is_active := (
					lower.state == MasteryCalc.NodeState.CHOSEN
					and upper.state == MasteryCalc.NodeState.CHOSEN
				)
				draw_line(
					_center_of(lower.rank_index, lower.option_index),
					_center_of(upper.rank_index, upper.option_index),
					_config.line_active_color if is_active else _config.line_color,
					_config.line_width_px,
					true
				)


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
			add_child(button)
			_buttons.append(button)


func _buttons_of_rank(rank_index: int) -> Array[MasteryNodeButton]:
	return _buttons.filter(
		func(button: MasteryNodeButton) -> bool: return button.rank_index == rank_index
	)


## Die Mitte eines Knotens in Pixeln der Glyphe.
func _center_of(rank_index: int, option_index: int) -> Vector2:
	return _tree.glyph_layout.positions[rank_index][option_index] * size
