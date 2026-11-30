class_name RuneListRow
extends Button
## Eine Zeile der Runen-Liste im Runen-Fenster: Bild, Name mit Stufe und Anzahl. Ein Klick meldet
## sich über `pressed` (das Fenster setzt die Rune in den ersten freien Platz); die Zeile lässt sich
## auch auf einen Platz ziehen.

const ICON_SHARE: float = 0.6
const ICON_LEFT_PX: float = 10.0


## Was beim Ziehen einer Zeile mitkommt.
class DragData:
	var rune_item_id: String


var _item: RuneItemDef = null


## Zeigt diese Rune mit diesem Text ("Durchbohren (Stufe 2) ×3") in einer Zeile dieser Höhe.
func show_rune(item: RuneItemDef, row_text: String, row_height_px: float) -> void:
	_item = item
	text = row_text
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size.y = row_height_px
	var icon_size := row_height_px * ICON_SHARE
	# Ein leeres Bild hält links den Platz frei, in dem das gezeichnete Symbol liegt.
	var spacer := PlaceholderTexture2D.new()
	spacer.size = Vector2(icon_size, icon_size)
	icon = spacer
	add_theme_color_override(&"icon_normal_color", Color.TRANSPARENT)
	add_theme_color_override(&"icon_hover_color", Color.TRANSPARENT)
	add_theme_color_override(&"icon_pressed_color", Color.TRANSPARENT)
	add_theme_color_override(&"icon_focus_color", Color.TRANSPARENT)
	var rune_icon := RuneIcon.new()
	add_child(rune_icon)
	rune_icon.show_rune(item, icon_size)
	rune_icon.position = Vector2(ICON_LEFT_PX, (row_height_px - icon_size) / 2.0)


func get_rune_item_id() -> String:
	return _item.id


## Die Daten eines Ziehens (für Tests; im Spiel ruft Godot `_get_drag_data`).
func get_drag_data_for_test() -> Variant:
	return _build_drag_data()


func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview := Label.new()
	preview.text = text
	set_drag_preview(preview)
	return _build_drag_data()


func _build_drag_data() -> DragData:
	var data := DragData.new()
	data.rune_item_id = _item.id
	return data
