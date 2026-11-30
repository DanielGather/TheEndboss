class_name RuneSlotButton
extends Button
## Ein Runenplatz im Runen-Fenster (PRD Stäbe/Runen/Passivbaum 5.7): zeigt die Rune darin oder ein
## Plus. Ein Klick meldet sich über `pressed` (das Fenster nimmt die Rune heraus); eine Rune aus der
## Liste lässt sich auch hierher ziehen (`rune_dropped`). Der Baustein kennt den `GameState` nicht.

## Eine Rune (Item-ID) wurde auf diesen Platz gezogen.
signal rune_dropped(slot_index: int, rune_item_id: String)

const EMPTY_TEXT: String = "+"
const ICON_SHARE: float = 0.7

## Der Platz: `RuneSocketing.SKILL_SLOT` oder ein Platz für Unterstützungs-Runen ab 0.
var slot_index: int = 0

var _rune_item_id: String = ""
var _icon: RuneIcon = null


## Zeigt diese Rune im Platz (`null` = frei). `is_active`: Passt sie zur Fertigkeit? Sonst ist sie
## mit `inactive_alpha` abgeblendet.
func show_rune(item: RuneItemDef, is_active: bool, inactive_alpha: float) -> void:
	_rune_item_id = item.id if item != null else ""
	text = EMPTY_TEXT if item == null else ""
	if _icon == null:
		_icon = RuneIcon.new()
		add_child(_icon)
	_icon.visible = item != null
	var icon_size := custom_minimum_size.x * ICON_SHARE
	_icon.show_rune(item, icon_size)
	_icon.position = (custom_minimum_size - Vector2(icon_size, icon_size)) / 2.0
	_icon.modulate.a = 1.0 if is_active else inactive_alpha


## Die Item-ID der Rune im Platz; leer = frei.
func get_rune_item_id() -> String:
	return _rune_item_id


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is RuneListRow.DragData


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	rune_dropped.emit(slot_index, (data as RuneListRow.DragData).rune_item_id)
