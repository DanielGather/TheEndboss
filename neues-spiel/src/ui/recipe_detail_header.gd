class_name RecipeDetailHeader
extends HBoxContainer
## Der Kopf der Detail-Spalte (RecipeDetailHeader.tsx in TheIdle): großes Symbol, Name, eine Zeile
## "Zusatzinfo · Sperrgrund" (der Sperrgrund rot, nur bei einem gesperrten Rezept) und "Im
## Besitz: n".
## Gemeinsam für alle Rezept-Fenster. Der Baustein zeigt nur, was er bekommt.

## Größe des Symbols (die Detail-Größe der Config).
@export var ui_config: RecipeUiConfig

@onready var _recipe_icon: RecipeIcon = %RecipeIcon
@onready var _name_label: Label = %NameLabel
@onready var _extra_info_label: Label = %ExtraInfoLabel
@onready var _meta_row: HBoxContainer = %MetaRow
@onready var _lock_label: Label = %LockLabel
@onready var _owned_label: Label = %OwnedLabel


## Zeigt den Kopf. `extra_info` ist die Zusatzinfo (z. B. die Ausrüstungsart "Kopf"; leer =
## nichts), `lock_text` der Grund, warum das Rezept gesperrt ist (z. B. "Schaffe Krypta Stufe 1";
## leer = frei), `owned_quantity` die Menge des Ergebnis-Items im Besitz. Ohne beides entfällt die
## Zeile.
func show_header(
	output_item: ItemDef, extra_info: String, lock_text: String, owned_quantity: int
) -> void:
	_recipe_icon.show_item(output_item, ui_config.detail_icon_size_px)
	_name_label.text = output_item.display_name
	var is_locked := not lock_text.is_empty()
	_meta_row.visible = is_locked or not extra_info.is_empty()
	_extra_info_label.visible = not extra_info.is_empty()
	_extra_info_label.text = "%s · " % extra_info if is_locked else extra_info
	_lock_label.visible = is_locked
	_lock_label.text = lock_text
	_owned_label.text = "Im Besitz: %d" % owned_quantity
