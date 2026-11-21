class_name MasteryNodeButton
extends Button
## Ein Knoten der Glyphe (PRD Feuerball-Talentbaum 8.2): ein Knopf mit dem Symbol der Option. Der
## Zustand zeigt sich nie nur in der Farbe: gesperrt = Schloss statt Symbol und abgeblendet,
## gewählt = Häkchen dazu und Feuerrahmen, Alternative = abgeblendet, wählbar = pulsiert. Hover und
## Fokus heben ihn leicht an (`UiMotion.hover`, PRD UI-Überarbeitung 5.5). Kennt den `GameState`
## nicht; die Glyphe setzt ihn (`show_node`).

## Rang (0-basiert) dieses Knotens.
var rank_index: int = 0
## Option (0-basiert) im Rang.
var option_index: int = 0
## Der zuletzt gezeigte Zustand.
var state: MasteryCalc.NodeState = MasteryCalc.NodeState.LOCKED

var _pulse: Tween = null


func _ready() -> void:
	mouse_entered.connect(UiMotion.hover.bind(self, true))
	mouse_exited.connect(UiMotion.hover.bind(self, false))
	focus_entered.connect(UiMotion.hover.bind(self, true))
	focus_exited.connect(UiMotion.hover.bind(self, false))


## Zeigt den Knoten `node` im Zustand `node_state`; `required_kills` ist die Schwelle seines Rangs.
## `is_selected` hebt den im Detailbereich gezeigten Knoten mit doppeltem Rahmen hervor.
func show_node(
	node: MasteryNodeDef,
	node_state: MasteryCalc.NodeState,
	required_kills: int,
	config: MasteryUiConfig,
	is_selected: bool
) -> void:
	state = node_state
	custom_minimum_size = Vector2.ONE * config.node_size_px
	focus_mode = Control.FOCUS_ALL
	add_theme_font_size_override(&"font_size", config.node_font_size)
	text = _symbol_for(node, config)
	tooltip_text = _tooltip_for(node, required_kills, config)
	var border_px := config.node_border_px * (2 if is_selected else 1)
	var style := _build_style(_color_for(config), config.node_background_color, border_px)
	for style_name: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(style_name, style)
	_update_pulse(config)


func _symbol_for(node: MasteryNodeDef, config: MasteryUiConfig) -> String:
	match state:
		MasteryCalc.NodeState.LOCKED:
			return config.lock_symbol
		MasteryCalc.NodeState.CHOSEN:
			return "%s%s" % [node.icon, config.chosen_symbol]
	return node.icon


func _tooltip_for(node: MasteryNodeDef, required_kills: int, config: MasteryUiConfig) -> String:
	if state == MasteryCalc.NodeState.LOCKED:
		var threshold := GermanNumberFormat.format_whole_number(required_kills)
		return "%s\n%s" % [node.display_name, config.locked_format.format({"kills": threshold})]
	return "%s\n%s" % [node.display_name, node.description]


func _color_for(config: MasteryUiConfig) -> Color:
	match state:
		MasteryCalc.NodeState.AVAILABLE:
			return config.available_color
		MasteryCalc.NodeState.CHOSEN:
			return config.chosen_color
		MasteryCalc.NodeState.ALTERNATIVE:
			return config.alternative_color
	return config.locked_color


static func _build_style(border: Color, background: Color, border_px: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_px)
	style.set_corner_radius_all(int(border_px * 4))
	return style


## Wählbare Knoten pulsieren, gesperrte und Alternativen treten abgeblendet zurück.
func _update_pulse(config: MasteryUiConfig) -> void:
	if _pulse != null:
		_pulse.kill()
		_pulse = null
	match state:
		MasteryCalc.NodeState.LOCKED, MasteryCalc.NodeState.ALTERNATIVE:
			modulate.a = config.dimmed_alpha
		MasteryCalc.NodeState.AVAILABLE:
			modulate.a = 1.0
			if is_inside_tree() and config.pulse_min_alpha < 1.0:
				var half_period := config.pulse_period_s / 2.0
				_pulse = create_tween().set_loops()
				_pulse.tween_property(self, "modulate:a", config.pulse_min_alpha, half_period)
				_pulse.tween_property(self, "modulate:a", 1.0, half_period)
		_:
			modulate.a = 1.0
