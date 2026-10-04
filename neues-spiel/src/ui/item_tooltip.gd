class_name ItemTooltip
extends VBoxContainer
## Der Inhalt des Infokastens am Zeiger (ItemTooltip.tsx in TheIdle): Symbol und Name des Items, ab
## Stufe 1 die Stufe ("+2"), darunter seine Werte als `ItemStatList` oder "Keine Werte", wenn alle
## Werte 0 sind. Ein neuer Wert taucht automatisch hier auf, weil `ItemStatList` über alle
## Charakterwerte geht (wie in der Schmiede).
##
## Godot setzt den Baustein als Tooltip ein (`GridItemView._make_custom_tooltip`): Es legt ihn in
## ein Popup mit der Theme-Variante `TooltipPanel` (Rahmen und Hintergrund), bestimmt Größe und Ort
## und hält den Rand zum Fenster ein (`placeTooltip` der Referenz entfällt). Der Baustein kennt den
## `GameState` nicht und rechnet nichts: Er bekommt das Item, seine Werte (schon mit dem
## Upgrade-Bonus, `CharacterStats.compute_item_stats`) und die Stufe.

## Farbe der Stufenmarke, Größe des Symbols und der Text ohne Werte.
@export var ui_config: InventoryGridUiConfig

var _item: GridEquipmentItemDef = null
var _item_stats: StatBlock = null
var _upgrade_level: int = 0

@onready var _icon: ItemIcon = %Icon
@onready var _name_label: Label = %NameLabel
@onready var _upgrade_label: Label = %UpgradeLabel
@onready var _stat_list: ItemStatList = %StatList
@onready var _no_stats_label: Label = %NoStatsLabel


func _ready() -> void:
	_icon.set_icon_size(ui_config.tooltip_icon_size_px)
	_upgrade_label.add_theme_color_override(&"font_color", ui_config.upgrade_badge_color)
	_no_stats_label.text = ui_config.no_stats_text
	_refresh()


## Zeigt dieses Item mit diesen Werten (schon mit dem Upgrade-Bonus) auf dieser Stufe (0 = nie
## verbessert, dann gibt es keine Stufenmarke). Darf vor dem Einhängen in den Baum aufgerufen
## werden: `_make_custom_tooltip` füllt den Baustein, bevor Godot ihn einhängt.
func show_item(item: GridEquipmentItemDef, item_stats: StatBlock, upgrade_level: int) -> void:
	_item = item
	_item_stats = item_stats
	_upgrade_level = upgrade_level
	if is_node_ready():
		_refresh()


func _refresh() -> void:
	if _item == null:
		return

	_icon.show_item(_item)
	_name_label.text = _item.display_name
	_upgrade_label.visible = _upgrade_level > 0
	_upgrade_label.text = "+%d" % _upgrade_level

	var has_stats := ItemStatList.has_any_stat(_item_stats)
	_stat_list.visible = has_stats
	_no_stats_label.visible = not has_stats
	if has_stats:
		_stat_list.show_stats(_item_stats)
