class_name LootSlot
extends PanelContainer
## Ein Slot des Loot-Rasters (`.inventory-slot` in LootPanel.tsx in TheIdle): Symbol, Name und
## "×Menge", oder ein leerer, abgeblendeter Slot. Der Name steht auch als Tooltip am Slot (`title`).
## Ein leerer Slot behält die Größe eines vollen (der Inhalt ist nur unsichtbar), damit das Raster
## nicht zusammenfällt.

var _is_empty: bool = true

@onready var _content: VBoxContainer = %Content
@onready var _icon: ItemIcon = %Icon
@onready var _name_label: Label = %NameLabel
@onready var _quantity_label: Label = %QuantityLabel


func _ready() -> void:
	show_empty()


## Zeigt dieses Item mit seiner Menge.
func show_item(item: ItemDef, quantity: int) -> void:
	_is_empty = false
	theme_type_variation = &"SlotPanel"
	tooltip_text = item.display_name
	_content.modulate.a = 1.0
	_icon.show_item(item, true)
	_name_label.text = item.display_name
	_quantity_label.text = "×%d" % quantity


## Zeigt einen leeren Slot.
func show_empty() -> void:
	_is_empty = true
	theme_type_variation = &"EmptySlotPanel"
	tooltip_text = ""
	_content.modulate.a = 0.0
	_name_label.text = ""
	_quantity_label.text = ""


func is_empty() -> bool:
	return _is_empty
