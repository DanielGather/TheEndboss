class_name UiTile
extends PanelContainer
## Eine Kachel (PRD UI-Überarbeitung, Etappe 5; neu, ohne Vorbild in TheIdle): ein Rahmen mit
## Inhalt, den man anklickt (Drücken und Loslassen auf der Kachel) oder mit Enter/Leertaste auslöst
## (`activated`). Hover und Tastaturfokus heben sie leicht an (`UiMotion.hover`) und zeigen den
## Hover-Rahmen. Der Inhalt lässt die Maus durch (`mouse_filter` IGNORE), sonst verlöre die Kachel
## beim Überfahren den Hover. Eine gesperrte Kachel (`is_locked`) lässt sich nicht auslösen und
## zeigt den normalen Mauszeiger und eine dunklere Fläche (PRD GUI-Untermenüs P14); mit Hover oder
## Fokus zeigt auch sie den Hover-Rahmen, damit der Fokus sichtbar bleibt. Aussehen im Theme:
## Varianten `Tile`, `TileHover` und `TileLocked`.

## Die Kachel wurde ausgelöst (Klick, Enter, Leertaste).
signal activated
## Hover oder Fokus hat begonnen oder geendet.
signal hover_changed(is_hovered: bool)

## Gesperrt: Klick, Enter und Leertaste lösen nichts aus.
var is_locked: bool = false:
	set(locked):
		is_locked = locked
		mouse_default_cursor_shape = (
			Control.CURSOR_ARROW if locked else Control.CURSOR_POINTING_HAND
		)
		_update_look()

var _is_mouse_over: bool = false
var _has_keyboard_focus: bool = false
var _is_pressing: bool = false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pivot_offset_ratio = Vector2(0.5, 0.5)
	theme_type_variation = &"Tile"
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(_on_focus_changed.bind(true))
	focus_exited.connect(_on_focus_changed.bind(false))


func is_hovered() -> bool:
	return _is_mouse_over or _has_keyboard_focus


func _gui_input(event: InputEvent) -> void:
	if is_locked:
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event != null and mouse_event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if mouse_event.pressed:
			_is_pressing = true
		elif _is_pressing:
			_is_pressing = false
			activated.emit()
		return
	if event.is_action_pressed(&"ui_accept"):
		accept_event()
		activated.emit()


func _on_mouse_entered() -> void:
	var was_hovered := is_hovered()
	_is_mouse_over = true
	_on_hover_state_changed(was_hovered)


func _on_mouse_exited() -> void:
	var was_hovered := is_hovered()
	_is_mouse_over = false
	_is_pressing = false
	_on_hover_state_changed(was_hovered)


func _on_focus_changed(is_focused: bool) -> void:
	var was_hovered := is_hovered()
	_has_keyboard_focus = is_focused
	_on_hover_state_changed(was_hovered)


## Hebt oder senkt die Kachel, wenn sich der Hover geändert hat, und zeigt den passenden Rahmen.
func _on_hover_state_changed(was_hovered: bool) -> void:
	if is_hovered() != was_hovered:
		UiMotion.hover(self, is_hovered())
		hover_changed.emit(is_hovered())
	_update_look()


func _update_look() -> void:
	if is_hovered():
		theme_type_variation = &"TileHover"
		return
	theme_type_variation = &"TileLocked" if is_locked else &"Tile"
