class_name RecipeMaterialEntry
extends HBoxContainer
## Eine Zutat eines Rezepts (ein `<li>` in RecipeMaterials.tsx in TheIdle): Symbol, Name und
## "vorhanden / benötigt". Fehlt etwas, ist die Menge rot. Eine Zutat, deren Item es nicht gibt,
## zeigt die ID statt des Namens und kein Symbol.

## Größe des Material-Symbols.
@export var ui_config: RecipeUiConfig

@onready var _icon: ItemIcon = %Icon
@onready var _name_label: Label = %NameLabel
@onready var _amount_label: Label = %AmountLabel


## Zeigt diese Zutat. `material` ist das Item (null, wenn es keins mit dieser ID gibt).
## `amount_format` (Platzhalter {needed}, {available}) ersetzt „vorhanden / benötigt“; leer = so.
func show_material(
	material: ItemDef, item_id: String, available: int, needed: int, amount_format: String = ""
) -> void:
	_icon.visible = material != null
	if material != null:
		_icon.set_icon_size(ui_config.material_icon_size_px)
		_icon.show_item(material)
	_name_label.text = item_id if material == null else material.display_name
	_amount_label.text = (
		"%d / %d" % [available, needed]
		if amount_format.is_empty()
		else amount_format.format({"needed": str(needed), "available": str(available)})
	)
	_amount_label.theme_type_variation = &"DangerLabel" if available < needed else &""
