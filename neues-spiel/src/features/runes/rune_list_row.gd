class_name RuneListRow
extends Button
## Eine Zeile im Fenster „Rune wählen“ (`RunePicker`): Bild, Name mit Stufe und Anzahl, darunter
## die Wirkung. Ein Klick meldet sich über `pressed` (das Fenster setzt die Rune in den Platz).

const ICON_SHARE: float = 0.6
const ICON_LEFT_PX: float = 10.0

var _item: RuneItemDef = null


## Zeigt diese Rune mit diesem Text ("Durchbohren (Stufe 2) ×3", darunter die Wirkung) in einer
## Zeile dieser Höhe.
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
