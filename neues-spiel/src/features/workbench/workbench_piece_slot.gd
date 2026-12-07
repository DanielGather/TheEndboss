class_name WorkbenchPieceSlot
extends PanelContainer
## Der Platz des Stücks in der Werkbank (PRD Item-Umschmieden 7, Etappe 4): Ein Rüstungs- oder
## Schmuckstück aus einem Raster lässt sich hierher ziehen. Es wird nur gewählt, nicht bewegt: Es
## bleibt liegen, wo es ist (PRD A2), auch im aktiven Raster. Ob ein Stück passt, sagt die Werkbank
## (`accepts`); solange eins darüber schwebt, leuchtet der Rand in `hover_color`.

## Ein passendes Stück wurde hier abgelegt.
signal piece_dropped(instance_id: String)

## Sagt, ob das Stück mit dieser Instanz-ID in die Werkbank darf: `func(id: String) -> bool`.
var accepts: Callable = Callable()
## Farbe des Rands, solange ein passendes Stück darüber schwebt.
var hover_color: Color = Color.WHITE

var _is_hovered: bool = false


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var fits := (
		data is GridDragData
		and accepts.is_valid()
		and bool(accepts.call((data as GridDragData).instance_id))
	)
	_set_hovered(fits)
	return fits


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_set_hovered(false)
	if data is GridDragData:
		piece_dropped.emit((data as GridDragData).instance_id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		_set_hovered(false)


func _set_hovered(is_hovered: bool) -> void:
	if _is_hovered == is_hovered:
		return
	_is_hovered = is_hovered
	queue_redraw()


func _draw() -> void:
	if not _is_hovered:
		return
	draw_rect(Rect2(Vector2.ZERO, size), hover_color, false, 2.0)
