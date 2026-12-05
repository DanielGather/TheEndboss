class_name RuneIcon
extends Control
## Das Symbol einer Rune im Runen-Fenster, gezeichnet aus ihrer Akzentfarbe, solange sie kein Bild
## hat: eine Fertigkeits-Rune ist ein runder Stein, eine Unterstützungs-Rune ein eckiger (so
## unterscheidet man sie auch ohne Farbe), die Stufe zeigen Punkte am unteren Rand. Hat die
## `ItemIconConfig` ein Bild für die Rune, zeigt es stattdessen das Bild.

const BORDER_DARKEN: float = 0.45
const BORDER_SHARE: float = 0.08
const CORNER_SHARE: float = 0.22
const PIP_SHARE: float = 0.07
const PIP_GAP_SHARE: float = 0.2
const PIP_BOTTOM_SHARE: float = 0.2
const PIP_COLOR: Color = Color(1.0, 1.0, 1.0, 0.92)
## Die Bilder der Runen (PRD Stäbe/Runen/Passivbaum 8).
const ICON_CONFIG: ItemIconConfig = preload("res://src/config/item_icon_config.tres")

var _item: ItemDef = null
## Der Rahmen einer verderbten Rune (entsteht beim ersten Stück); sonst `null`.
var _mark: CorruptedRuneMark = null


## Zeigt diese Rune (`null` = nichts) in dieser Kantenlänge: einen Stapel (`RuneItemDef`) oder eine
## verderbte Rune (`CorruptedRuneItemDef`, mit ihrem Rahmen und dem Zeichen von `bonus`; Etappe 9).
func show_rune(item: ItemDef, size_px: float, bonus: CorruptionBonusDef = null) -> void:
	_item = item
	custom_minimum_size = Vector2(size_px, size_px)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Die Bilder sind weich gezeichnet, nicht Pixel-Art.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_show_mark(item is CorruptedRuneItemDef, bonus)
	queue_redraw()


## Der Rahmen der verderbten Rune, oder `null`, wenn keiner zu sehen ist.
func get_mark() -> CorruptedRuneMark:
	return _mark if _mark != null and _mark.visible else null


func _show_mark(is_corrupted: bool, bonus: CorruptionBonusDef) -> void:
	if not is_corrupted:
		if _mark != null:
			_mark.visible = false
		return
	if _mark == null:
		_mark = CorruptedRuneMark.new()
		add_child(_mark)
	_mark.visible = true
	_mark.position = Vector2.ZERO
	_mark.size = size
	_mark.show_bonus(bonus)


## Das Bild dieser Rune, oder `null`, wenn es keins gibt (dann ist sie gezeichnet).
func get_picture() -> Texture2D:
	return ICON_CONFIG.get_texture(_item.icon_ref) if _item != null else null


## Die Stufe der Rune (Punkte am unteren Rand).
func _get_level() -> int:
	if _item is CorruptedRuneItemDef:
		return (_item as CorruptedRuneItemDef).level
	if _item is TriggerRuneItemDef:
		return (_item as TriggerRuneItemDef).level
	return (_item as RuneItemDef).level


func _draw() -> void:
	if _item == null:
		return
	var edge := minf(size.x, size.y)
	var center := size / 2.0
	var picture := get_picture()
	if picture != null:
		draw_texture_rect(
			picture, Rect2(center - Vector2(edge, edge) / 2.0, Vector2(edge, edge)), false
		)
		return
	var border := _item.color.darkened(BORDER_DARKEN)
	if _item is RuneItemDef and (_item as RuneItemDef).is_skill_rune():
		draw_circle(center, edge / 2.0, border)
		draw_circle(center, edge / 2.0 - edge * BORDER_SHARE, _item.color)
		return
	if _item is TriggerRuneItemDef:
		_draw_diamond(center, edge, border)
	else:
		_draw_square(center, edge, border)
	var gap := edge * PIP_GAP_SHARE
	var level := _get_level()
	var first_x := center.x - gap * (level - 1) / 2.0
	for pip_index in level:
		draw_circle(
			Vector2(first_x + gap * pip_index, center.y + edge / 2.0 - edge * PIP_BOTTOM_SHARE),
			edge * PIP_SHARE,
			PIP_COLOR
		)


## Eine Unterstützungs-Rune: ein eckiger Stein mit runden Ecken.
func _draw_square(center: Vector2, edge: float, border: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = _item.color
	style.border_color = border
	style.set_border_width_all(maxi(1, roundi(edge * BORDER_SHARE)))
	style.set_corner_radius_all(roundi(edge * CORNER_SHARE))
	draw_style_box(style, Rect2(center - Vector2(edge, edge) / 2.0, Vector2(edge, edge)))


## Eine Auslöser-Rune (PRD Zauber, Auslöser, Runenwörter 5.3): eine Raute, damit man sie auch ohne
## Farbe von Fertigkeits- und Unterstützungs-Runen unterscheidet.
func _draw_diamond(center: Vector2, edge: float, border: Color) -> void:
	var half := edge / 2.0
	var outer := PackedVector2Array(
		[
			center + Vector2(0, -half),
			center + Vector2(half, 0),
			center + Vector2(0, half),
			center + Vector2(-half, 0)
		]
	)
	draw_colored_polygon(outer, border)
	var inner_half := half - edge * BORDER_SHARE * 1.4
	var inner := PackedVector2Array(
		[
			center + Vector2(0, -inner_half),
			center + Vector2(inner_half, 0),
			center + Vector2(0, inner_half),
			center + Vector2(-inner_half, 0)
		]
	)
	draw_colored_polygon(inner, _item.color)
