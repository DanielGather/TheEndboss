class_name RecipeDetailHeader
extends HBoxContainer
## Der Kopf der Detail-Spalte (RecipeDetailHeader.tsx in TheIdle): großes Symbol, Name, eine Zeile
## "Zusatzinfo · benötigtes Level" (das Level rot, wenn es noch fehlt) und "Im Besitz: n".
## Gemeinsam für alle Rezept-Fenster. Der Baustein zeigt nur, was er bekommt.

## Größe des Symbols (die Detail-Größe der Config).
@export var ui_config: RecipeUiConfig

var _flash_tween: Tween = null

@onready var _recipe_icon: RecipeIcon = %RecipeIcon
@onready var _name_label: Label = %NameLabel
@onready var _extra_info_label: Label = %ExtraInfoLabel
@onready var _level_label: Label = %LevelLabel
@onready var _owned_label: Label = %OwnedLabel


## Zeigt den Kopf. `extra_info` ist die Zusatzinfo vor dem Level (z. B. die Ausrüstungsart "Kopf";
## leer = nichts), `level_label` z. B. "Schmelz-Level 1", `owned_quantity` die Menge des
## Ergebnis-Items im Besitz.
func show_header(
	output_item: ItemDef,
	extra_info: String,
	level_label: String,
	is_level_missing: bool,
	owned_quantity: int
) -> void:
	_recipe_icon.show_item(output_item, ui_config.detail_icon_size_px)
	_name_label.text = output_item.display_name
	_extra_info_label.visible = not extra_info.is_empty()
	_extra_info_label.text = "%s · " % extra_info
	_level_label.text = level_label
	_level_label.theme_type_variation = &"DangerLabel" if is_level_missing else &"DimLabel"
	_owned_label.text = "Im Besitz: %d" % owned_quantity


## Lässt das Symbol in dieser Farbe aufblitzen und über `duration_s` Sekunden zur normalen Farbe
## zurückkehren. `brightness` hellt die Farbe am Anfang auf (1 = Farbe wie sie ist).
func flash_icon(flash_color: Color, brightness: float, duration_s: float) -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	_recipe_icon.modulate = Color(
		flash_color.r * brightness, flash_color.g * brightness, flash_color.b * brightness, 1.0
	)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_recipe_icon, "modulate", Color.WHITE, duration_s)


## Die Farbe, die das Symbol gerade hat (zum Prüfen; Weiß = kein Blitz).
func get_icon_modulate() -> Color:
	return _recipe_icon.modulate
