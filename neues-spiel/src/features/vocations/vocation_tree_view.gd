class_name VocationTreeView
extends Control
## Der Baum einer Berufung (PRD Berufungen und Passivbaum 4.5): Stamm unten, Gabel nach oben, die
## zwei Kernregeln als große, gegenüberliegende Knoten oben links und rechts. Je Knoten ein
## `VocationNodeButton`, daneben Name und Wirkung (nach außen, damit Linien frei bleiben). Die
## Linien zwischen zwei vergebenen Knoten leuchten in der Akzentfarbe. Kennt den `GameState` nicht:
## Die Seite gibt Berufung und Zustände (`show_tree`) und hört auf die Wünsche.

## Der Spieler will diesen Knoten vergeben.
signal allocate_requested(node_id: StringName)
## Der Spieler will diesen Knoten zurücknehmen.
signal refund_requested(node_id: StringName)

@export var ui_config: VocationUiConfig

var _vocation: VocationDef = null
var _buttons: Dictionary[StringName, VocationNodeButton] = {}
var _captions: Dictionary[StringName, VBoxContainer] = {}


func _ready() -> void:
	resized.connect(_place)


## Zeigt diese Berufung; je Knoten sein Zustand und die Zeile für den Tooltip.
func show_tree(
	vocation: VocationDef,
	states: Dictionary[StringName, VocationNodeButton.State],
	reasons: Dictionary[StringName, String]
) -> void:
	if vocation != _vocation:
		_vocation = vocation
		_build()
	for node_id in _buttons:
		_buttons[node_id].show_state(
			states.get(node_id, VocationNodeButton.State.BLOCKED), reasons.get(node_id, "")
		)
	_place()
	queue_redraw()


## Der Knopf dieses Knotens (für Tests), oder null.
func get_node_button(node_id: StringName) -> VocationNodeButton:
	return _buttons.get(node_id)


## Der erste Knopf, der sich vergeben lässt (für den Tastaturfokus), sonst der erste Knoten.
func get_focus_target() -> Control:
	for node_id in _buttons:
		if _buttons[node_id].state == VocationNodeButton.State.AVAILABLE:
			return _buttons[node_id]
	return null if _buttons.is_empty() else _buttons.values()[0]


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_buttons.clear()
	_captions.clear()
	for node_def in _vocation.nodes:
		var button := VocationNodeButton.new()
		button.setup(node_def, _vocation, ui_config)
		button.pressed.connect(allocate_requested.emit.bind(node_def.id))
		button.refund_requested.connect(refund_requested.emit.bind(node_def.id))
		add_child(button)
		_buttons[node_def.id] = button
		var caption := VBoxContainer.new()
		caption.theme_type_variation = &"TightVBox"
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var width := (
			ui_config.core_label_width_px if node_def.is_core else ui_config.node_label_width_px
		)
		caption.add_child(_caption_label(node_def.display_name, &"", width))
		if node_def.is_core:
			caption.add_child(_caption_label(ui_config.core_badge_text, &"BadgeLabel", width))
		caption.add_child(_caption_label(node_def.get_description(), &"DimLabel", width))
		add_child(caption)
		_captions[node_def.id] = caption


func _caption_label(text: String, variation: StringName, width_px: float) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size.x = width_px
	return label


## Setzt Knöpfe und Beschriftungen an ihre Plätze (siehe Klassenkommentar).
func _place() -> void:
	if _vocation == null or _buttons.is_empty():
		return
	var layout := _compute_layout()
	for node_id in _buttons:
		var button := _buttons[node_id]
		var center: Vector2 = layout[node_id]
		button.position = center - button.size / 2.0
		var caption := _captions[node_id]
		caption.size = caption.get_combined_minimum_size()
		var gap := button.get_radius() + 14.0
		if button.node_def.is_core:
			_align_caption(caption, HORIZONTAL_ALIGNMENT_CENTER)
			caption.position = center - Vector2(caption.size.x / 2.0, gap + caption.size.y)
			continue
		var goes_left := center.x < size.x / 2.0 - 1.0
		_align_caption(
			caption, HORIZONTAL_ALIGNMENT_RIGHT if goes_left else HORIZONTAL_ALIGNMENT_LEFT
		)
		var left := center.x - gap - caption.size.x if goes_left else center.x + gap
		caption.position = Vector2(left, center.y - caption.size.y / 2.0)
	queue_redraw()


func _align_caption(caption: VBoxContainer, alignment: HorizontalAlignment) -> void:
	for label: Label in caption.get_children():
		label.horizontal_alignment = alignment


## Platz über dem Baum für die Beschriftungen der Kernregeln (sie stehen über ihrem Knoten).
func _get_top_pad() -> float:
	var tallest := 0.0
	for node_id in _captions:
		if _buttons[node_id].node_def.is_core:
			tallest = maxf(tallest, _captions[node_id].get_combined_minimum_size().y)
	return ui_config.core_radius_px + 24.0 + tallest


## Mitte jedes Knotens: Tiefe (Zahl der Vorgänger) von unten nach oben, Seite des Asts nach der
## Gabel (erster Ast links, zweiter rechts), je höher, desto weiter außen.
func _compute_layout() -> Dictionary[StringName, Vector2]:
	var depths: Dictionary[StringName, int] = {}
	var children: Dictionary[StringName, Array] = {}
	var max_depth := 1
	for node_def in _vocation.nodes:
		depths[node_def.id] = _depth_of(node_def)
		max_depth = maxi(max_depth, depths[node_def.id])
		if node_def.parent_id != &"":
			if not children.has(node_def.parent_id):
				children[node_def.parent_id] = []
			children[node_def.parent_id].append(node_def.id)
	var sides := _compute_sides(children)
	var fork_depth := max_depth
	for node_id in sides:
		if sides[node_id] != 0.0:
			fork_depth = mini(fork_depth, depths[node_id] - 1)
	var pad := ui_config.node_radius_px + 24.0
	var row_gap := minf(ui_config.row_gap_px, (size.y - pad - _get_top_pad()) / max_depth)
	var reach := minf(
		ui_config.branch_offset_px, size.x / 2.0 - ui_config.core_label_width_px / 2.0 - pad
	)
	var layout: Dictionary[StringName, Vector2] = {}
	for node_def in _vocation.nodes:
		var depth := depths[node_def.id]
		var spread := 0.0
		if sides[node_def.id] != 0.0:
			var share := float(depth - fork_depth) / maxf(max_depth - fork_depth, 1.0)
			spread = sides[node_def.id] * reach * (0.4 + 0.6 * share)
		layout[node_def.id] = Vector2(size.x / 2.0 + spread, size.y - pad - depth * row_gap)
	return layout


## -1 links, +1 rechts, 0 im Stamm: jedes Kind eines Knotens mit mehreren Kindern beginnt einen
## Ast; seine Nachfahren erben die Seite.
func _compute_sides(children: Dictionary[StringName, Array]) -> Dictionary[StringName, float]:
	var sides: Dictionary[StringName, float] = {}
	for node_def in _vocation.nodes:
		sides[node_def.id] = 0.0
	for node_def in _vocation.nodes:
		var parent_id := node_def.parent_id
		if parent_id == &"" or children[parent_id].size() < 2:
			sides[node_def.id] = sides.get(parent_id, 0.0) if parent_id != &"" else 0.0
			continue
		var branch_index := children[parent_id].find(node_def.id)
		sides[node_def.id] = -1.0 if branch_index == 0 else 1.0
	return sides


func _depth_of(node_def: VocationNodeDef) -> int:
	var depth := 0
	var current := node_def
	for _step in _vocation.nodes.size():
		if current == null or current.parent_id == &"":
			break
		depth += 1
		current = _vocation.find_node_def(current.parent_id)
	return depth


func _draw() -> void:
	if _vocation == null:
		return
	for node_def in _vocation.nodes:
		if node_def.parent_id == &"" or not _buttons.has(node_def.parent_id):
			continue
		var child := _buttons[node_def.id]
		var parent := _buttons[node_def.parent_id]
		var is_lit := (
			child.state == VocationNodeButton.State.ALLOCATED
			and parent.state == VocationNodeButton.State.ALLOCATED
		)
		var color := _vocation.accent_color if is_lit else ui_config.idle_color
		var from := parent.position + parent.size / 2.0
		var to := child.position + child.size / 2.0
		if is_lit:
			draw_line(from, to, Color(_vocation.glow_color, 0.35), ui_config.line_width_px * 3.0)
		draw_line(from, to, color, ui_config.line_width_px, true)
