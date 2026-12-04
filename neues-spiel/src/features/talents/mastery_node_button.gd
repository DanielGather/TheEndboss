class_name MasteryNodeButton
extends Button
## Ein Knoten der Glyphe (PRD Feuerball-Talentbaum 8.2): ein Knopf mit dem Symbol der Option. Der
## Zustand zeigt sich nie nur in der Farbe: gesperrt = grau mit Schloss, gewählt = farbig mit
## Häkchen und leuchtendem Rahmen, Alternative = grau ohne Abzeichen, wählbar = pulsiert. Die Form
## sagt, was der Knoten tut (`MasteryNodeDef.Shape`). Hover und Fokus heben ihn leicht an
## (`UiMotion.hover`, PRD UI-Überarbeitung 5.5). Kennt den `GameState` nicht; die Glyphe setzt ihn
## (`show_node`).

## Rechtsklick: abwählen.
signal deselect_requested

const GRAYSCALE_SHADER: Shader = preload("res://src/features/talents/grayscale.gdshader")

## Rang (0-basiert) dieses Knotens.
var rank_index: int = 0
## Option (0-basiert) im Rang.
var option_index: int = 0
## Der zuletzt gezeigte Zustand.
var state: MasteryCalc.NodeState = MasteryCalc.NodeState.LOCKED
## Ausgewählt, aber noch nicht bestätigt? Gilt ab dem nächsten `show_node`.
var is_pending: bool = false

var _pulse: Tween = null
var _badge: Label = null
var _element_hint: String = ""


func _ready() -> void:
	mouse_entered.connect(UiMotion.hover.bind(self, true))
	mouse_exited.connect(UiMotion.hover.bind(self, false))
	focus_entered.connect(UiMotion.hover.bind(self, true))
	focus_exited.connect(UiMotion.hover.bind(self, false))


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"talent_deselect"):
		deselect_requested.emit()
		accept_event()


## Zeigt den Knoten `node` im Zustand `node_state`; `lock_text` sagt, warum er gesperrt ist.
## `is_selected` hebt den im Detailbereich gezeigten Knoten mit doppeltem Rahmen hervor.
## `element_hint` (nicht leer): Das Talent wirkt mit dem Element des Zaubers nicht; der Knoten ist
## grau und der Tooltip sagt es.
func show_node(
	node: MasteryNodeDef,
	node_state: MasteryCalc.NodeState,
	lock_text: String,
	config: MasteryUiConfig,
	is_selected: bool,
	element_hint: String = ""
) -> void:
	state = node_state
	_element_hint = element_hint
	custom_minimum_size = Vector2.ONE * config.node_size_px
	focus_mode = Control.FOCUS_ALL
	add_theme_font_size_override(&"font_size", config.node_font_size)
	icon = node.icon_texture
	expand_icon = true
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text = node.icon if node.icon_texture == null else ""
	tooltip_text = _tooltip_for(node, lock_text)
	var border_px := config.node_border_px * (2 if is_selected else 1)
	var style := _build_style(node.shape, border_px, config)
	for style_name: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(style_name, style)
	_update_material()
	_update_badge(config)
	_update_pulse(config)


## Das Zeichen des Abzeichens (Schloss, Häkchen); leer = keines.
func get_badge_text() -> String:
	return _badge.text if _badge != null else ""


func _update_material() -> void:
	var is_gray := (
		not _element_hint.is_empty()
		or not (state == MasteryCalc.NodeState.AVAILABLE or state == MasteryCalc.NodeState.CHOSEN)
	)
	if not is_gray:
		material = null
		return
	if material == null:
		var gray_material := ShaderMaterial.new()
		gray_material.shader = GRAYSCALE_SHADER
		material = gray_material


## Das Abzeichen sitzt unten rechts auf dem Rand des Knotens.
func _update_badge(config: MasteryUiConfig) -> void:
	if _badge == null:
		_badge = Label.new()
		_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(_badge)
	match state:
		MasteryCalc.NodeState.LOCKED, MasteryCalc.NodeState.UNREACHABLE:
			_badge.text = config.lock_symbol
		MasteryCalc.NodeState.CHOSEN:
			_badge.text = config.pending_symbol if is_pending else config.chosen_symbol
		_:
			_badge.text = ""
	_badge.visible = not _badge.text.is_empty()
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = config.node_background_color
	badge_style.border_color = _color_for(config)
	badge_style.set_border_width_all(1)
	badge_style.set_corner_radius_all(ceili(config.badge_size_px / 2.0))
	_badge.add_theme_stylebox_override(&"normal", badge_style)
	_badge.add_theme_font_size_override(&"font_size", config.badge_font_size)
	_badge.add_theme_color_override(&"font_color", config.badge_text_color)
	_badge.custom_minimum_size = Vector2.ONE * config.badge_size_px
	_badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_badge.position += Vector2.ONE * config.node_border_px


func _tooltip_for(node: MasteryNodeDef, lock_text: String) -> String:
	var tooltip := "%s\n%s" % [node.display_name, node.description]
	if not lock_text.is_empty():
		tooltip = "%s\n%s" % [node.display_name, lock_text]
	if not _element_hint.is_empty():
		tooltip += "\n" + _element_hint
	return tooltip


func _color_for(config: MasteryUiConfig) -> Color:
	match state:
		MasteryCalc.NodeState.AVAILABLE:
			return config.available_color
		MasteryCalc.NodeState.CHOSEN:
			return config.available_color if is_pending else config.chosen_color
		MasteryCalc.NodeState.ALTERNATIVE:
			return config.alternative_color
	return config.locked_color


func _build_style(
	shape: MasteryNodeDef.Shape, border_px: int, config: MasteryUiConfig
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = config.node_background_color
	style.border_color = _color_for(config)
	style.set_border_width_all(border_px)
	style.set_content_margin_all(config.node_icon_margin_px)
	var is_round := shape == MasteryNodeDef.Shape.ROUND
	style.set_corner_radius_all(
		ceili(config.node_size_px / 2.0) if is_round else config.node_square_radius_px
	)
	if state == MasteryCalc.NodeState.CHOSEN:
		style.shadow_color = Color(_color_for(config), 0.5)
		style.shadow_size = config.node_glow_px
	return style


## Wählbare Knoten pulsieren, gesperrte und Alternativen treten abgeblendet zurück.
func _update_pulse(config: MasteryUiConfig) -> void:
	if _pulse != null:
		_pulse.kill()
		_pulse = null
	match state:
		MasteryCalc.NodeState.CHOSEN:
			modulate.a = 1.0
		MasteryCalc.NodeState.AVAILABLE:
			modulate.a = 1.0
			if is_inside_tree() and config.pulse_min_alpha < 1.0:
				var half_period := config.pulse_period_s / 2.0
				_pulse = create_tween().set_loops()
				_pulse.tween_property(self, "modulate:a", config.pulse_min_alpha, half_period)
				_pulse.tween_property(self, "modulate:a", 1.0, half_period)
		_:
			modulate.a = config.dimmed_alpha
