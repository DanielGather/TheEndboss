class_name RecipeIcon
extends PanelContainer
## Der Rahmen um das Symbol eines Rezepts (RecipeIcon.tsx in TheIdle), in der Liste links und oben
## im Detail. Darin steckt das Symbol des Ergebnis-Items, immer quadratisch, mit dem Abstand
## `icon_inset_px` zum Rahmen. Ein echtes Rezept-Symbol käme später nur hier statt des Item-Symbols:
## Liste und Detail aller Rezept-Fenster ziehen mit.

## Größen und Abstand (RECIPE_ICON_UI in der Referenz).
@export var ui_config: RecipeUiConfig

@onready var _icon: ItemIcon = %Icon


## Zeigt das Symbol dieses Items in einem Rahmen der Kantenlänge `size_px`.
func show_item(output_item: ItemDef, size_px: int) -> void:
	custom_minimum_size = Vector2(size_px, size_px)
	_icon.set_icon_size(size_px - 2 * ui_config.icon_inset_px)
	_icon.show_item(output_item, true)
