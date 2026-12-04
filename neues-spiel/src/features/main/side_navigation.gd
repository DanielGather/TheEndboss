class_name SideNavigation
extends Container
## Die Navigation der Seitenleiste (PRD UI-Überarbeitung 5.1): Gruppen mit Überschrift und Knöpfe
## mit Symbol in einer Spalte (`%Navigation`), dahinter ein Marker (`%NavMarker`), der zum
## gewählten Knopf gleitet (`UiMotion.slide_to`). Die Hauptszene baut die Einträge und entscheidet,
## was ein Knopf tut; hier steht nur, wie sie aussehen und wo der Marker sitzt. Ordnet sich die
## Spalte neu (andere UI-Größe), sitzt der Marker ohne Animation wieder auf dem gewählten Knopf.

var _selected: Button = null

@onready var _marker: Panel = %NavMarker
@onready var _list: VBoxContainer = %Navigation


func _ready() -> void:
	_marker.visible = false
	_list.sort_children.connect(_on_list_sorted)


func _get_minimum_size() -> Vector2:
	if _list == null:
		return Vector2.ZERO
	return _list.get_combined_minimum_size()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN and _list != null:
		fit_child_in_rect(_list, Rect2(Vector2.ZERO, size))


## Eine Gruppenüberschrift unter den bisherigen Einträgen.
func add_group(title: String) -> Label:
	var label := Label.new()
	label.text = title
	label.uppercase = true
	label.theme_type_variation = &"NavGroupLabel"
	_list.add_child(label)
	return label


## Ein Abstand, der die folgenden Einträge an das untere Ende der Leiste schiebt.
func add_spacer() -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_child(spacer)


## Ein Knopf mit Symbol unter den bisherigen Einträgen; was er tut, verdrahtet die Hauptszene.
func add_entry(text: String, icon: Texture2D) -> Button:
	var button := Button.new()
	button.text = text
	button.icon = icon
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.theme_type_variation = &"SideNavButton"
	_list.add_child(button)
	return button


## Zeigt oder entfernt einen Punkt rechts im Knopf (der Eintrag hat etwas Neues).
func set_attention(button: Button, is_on: bool, color: Color, radius_px: float) -> void:
	var dot := button.get_node_or_null(^"AttentionDot") as Control
	if not is_on:
		if dot != null:
			button.remove_child(dot)
			dot.queue_free()
		return
	if dot != null:
		return
	dot = Control.new()
	dot.name = "AttentionDot"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.anchor_left = 1.0
	dot.anchor_right = 1.0
	dot.anchor_top = 0.5
	dot.anchor_bottom = 0.5
	dot.offset_left = -radius_px * 2.0 - radius_px * 2.5
	dot.offset_right = -radius_px * 2.5
	dot.offset_top = -radius_px
	dot.offset_bottom = radius_px
	dot.draw.connect(func() -> void: dot.draw_circle(dot.size / 2.0, radius_px, color))
	button.add_child(dot)


## Setzt den Marker auf diesen Knopf. Er gleitet dorthin; beim ersten Mal steht er sofort da.
func select(button: Button) -> void:
	var is_first := _selected == null
	_selected = button
	_marker.visible = true
	if is_first:
		UiMotion.jump_to(_marker, _rect_of(button))
	else:
		UiMotion.slide_to(_marker, _rect_of(button))


func _on_list_sorted() -> void:
	if _selected != null:
		UiMotion.jump_to(_marker, _rect_of(_selected))


func _rect_of(button: Button) -> Rect2:
	return Rect2(_list.position + button.position, button.size)
