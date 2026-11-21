class_name UiTabs
extends Container
## Reiter (PRD UI-Überarbeitung, Etappe 6; neu, ohne Vorbild in TheIdle): Knöpfe in einer Reihe,
## unter dem gewählten ein Strich, der zum neu gewählten gleitet (`UiMotion.slide_to`). Ein Klick
## meldet `tab_selected`; `select` wählt ohne Meldung. Die Dicke des Strichs ist die Konstante
## `marker_thickness` des Theme-Typs `UiTabs`.

## Der Spieler hat diesen Reiter gewählt (0-basiert).
signal tab_selected(index: int)

var _selected: int = 0
var _group: ButtonGroup = ButtonGroup.new()
var _marker: Panel = Panel.new()
var _row: HBoxContainer = HBoxContainer.new()


func _init() -> void:
	_marker.theme_type_variation = &"TabMarker"
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marker)
	_row.theme_type_variation = &"TightHBox"
	add_child(_row)
	_row.sort_children.connect(_place_marker.bind(false))


func _get_minimum_size() -> Vector2:
	return _row.get_combined_minimum_size()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		fit_child_in_rect(_row, Rect2(Vector2.ZERO, size))


## Ein Reiter je Titel; der gewählte bleibt, solange es ihn noch gibt, sonst der erste.
func set_tabs(titles: Array[String]) -> void:
	for old_button in _row.get_children():
		_row.remove_child(old_button)
		old_button.queue_free()
	for tab_index in titles.size():
		var button := Button.new()
		button.text = titles[tab_index]
		button.toggle_mode = true
		button.button_group = _group
		button.theme_type_variation = &"TabButton"
		button.pressed.connect(_on_tab_pressed.bind(tab_index))
		_row.add_child(button)
	if _selected >= titles.size():
		_selected = 0
	if not titles.is_empty():
		get_tab_buttons()[_selected].button_pressed = true


## Wählt diesen Reiter, ohne `tab_selected` zu melden; der Strich gleitet dorthin.
func select(index: int) -> void:
	_selected = index
	get_tab_buttons()[index].button_pressed = true
	_place_marker(true)


func get_selected() -> int:
	return _selected


func get_tab_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for button in _row.get_children():
		buttons.append(button as Button)
	return buttons


## Färbt den Strich ein, z. B. in der Akzentfarbe des Inhalts (Regel 14).
func set_marker_color(color: Color) -> void:
	var marker_style := _marker.get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
	marker_style.bg_color = color
	_marker.add_theme_stylebox_override(&"panel", marker_style)


## Der Strich unter dem gewählten Reiter (zum Prüfen).
func get_marker() -> Control:
	return _marker


func _on_tab_pressed(index: int) -> void:
	_selected = index
	_place_marker(true)
	tab_selected.emit(index)


func _place_marker(animated: bool) -> void:
	var buttons := get_tab_buttons()
	if _selected >= buttons.size():
		_marker.visible = false
		return
	_marker.visible = true
	var button := buttons[_selected]
	var thickness := float(get_theme_constant(&"marker_thickness", &"UiTabs"))
	var target := Rect2(
		_row.position + button.position + Vector2(0.0, button.size.y - thickness),
		Vector2(button.size.x, thickness)
	)
	if animated:
		UiMotion.slide_to(_marker, target)
	else:
		UiMotion.jump_to(_marker, target)
