class_name VocationNodeButton
extends Button
## Ein Knoten im Baum der Berufung (PRD Berufungen und Passivbaum 4.5): ein Kreis, die Kernregel
## größer mit doppeltem Ring. Vergeben: gefüllt in der Akzentfarbe; vergebbar: Ring in der
## Akzentfarbe; gesperrt: grau; die gesperrte Kernregel ist durchgestrichen. Klick und Enter
## vergeben (`pressed`), Rechtsklick und Entf (`ui_text_delete`) nehmen zurück
## (`refund_requested`). Der Tooltip nennt Name, Wirkung und Zustand oder Grund.

## Der Spieler will diesen Knoten zurücknehmen (Rechtsklick, Entf).
signal refund_requested

## Wie der Knoten gerade steht.
enum State { ALLOCATED, AVAILABLE, BLOCKED, CORE_LOCKED }

var node_def: VocationNodeDef = null
var state: State = State.BLOCKED

var _accent: Color = Color.WHITE
var _glow: Color = Color.WHITE
var _config: VocationUiConfig = null


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## Baut den Knoten für diese Berufung.
func setup(shown_node: VocationNodeDef, vocation: VocationDef, config: VocationUiConfig) -> void:
	node_def = shown_node
	_accent = vocation.accent_color
	_glow = vocation.glow_color
	_config = config
	name = "Node_%s" % shown_node.id
	custom_minimum_size = Vector2.ONE * get_radius() * 2.0
	size = custom_minimum_size


## Zeigt diesen Zustand mit dieser Zeile im Tooltip (Zustand oder Grund).
func show_state(new_state: State, reason: String) -> void:
	state = new_state
	tooltip_text = "%s\n%s\n\n%s" % [node_def.display_name, node_def.get_description(), reason]
	queue_redraw()


func get_radius() -> float:
	if _config == null or node_def == null:
		return 0.0
	return _config.core_radius_px if node_def.is_core else _config.node_radius_px


func _gui_input(event: InputEvent) -> void:
	var mouse_event := event as InputEventMouseButton
	if (
		mouse_event != null
		and mouse_event.pressed
		and mouse_event.button_index == MOUSE_BUTTON_RIGHT
	):
		accept_event()
		refund_requested.emit()
		return
	if event.is_action_pressed(&"ui_text_delete"):
		accept_event()
		refund_requested.emit()


func _draw() -> void:
	if _config == null:
		return
	var center := size / 2.0
	var radius := get_radius() - 3.0
	var fill := _config.blocked_fill_color
	var ring := _config.idle_color
	match state:
		State.ALLOCATED:
			fill = _accent
			ring = _glow
		State.AVAILABLE:
			ring = _accent
			draw_circle(center, radius + 3.0, Color(_accent, 0.25))
	draw_circle(center, radius, fill)
	draw_arc(center, radius, 0.0, TAU, 48, ring, 3.0, true)
	if node_def.is_core:
		draw_arc(center, radius * 0.72, 0.0, TAU, 48, ring, 2.0, true)
		_draw_core_mark(center, radius * 0.34, ring)
	if state == State.CORE_LOCKED:
		var reach := Vector2(radius, -radius) * 0.85
		draw_line(center - reach, center + reach, _config.strike_color, 4.0, true)
	if has_focus():
		draw_arc(center, radius + 5.0, 0.0, TAU, 48, Color.WHITE, 2.0, true)


## Die Raute in der Mitte einer Kernregel.
func _draw_core_mark(center: Vector2, reach: float, color: Color) -> void:
	var diamond := PackedVector2Array(
		[
			center + Vector2(0.0, -reach),
			center + Vector2(reach, 0.0),
			center + Vector2(0.0, reach),
			center + Vector2(-reach, 0.0),
		]
	)
	draw_colored_polygon(diamond, color)
