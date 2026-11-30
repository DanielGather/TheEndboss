class_name ItemIcon
extends Control
## Das Symbol eines Items (ItemIcon.tsx in TheIdle): Hat die `ItemIconConfig` ein Bild für sein
## `icon_ref`, steht das Bild da (scharfe Pixel-Art), sonst ein farbiger Platzhalter. Ein Rohstoff
## ist ein Kreis, Ausrüstung ein abgerundetes Quadrat; `is_forced_square` erzwingt das Quadrat für
## Raster und Rezeptrahmen. Farben, Bilder und Rahmen stehen in der Config (Regel 8), nicht hier.
##
## Der Baustein kennt den `GameState` nicht: Wer ihn einsetzt, sagt ihm das Item.

## Welche Symbole es gibt und wie der Platzhalter aussieht.
@export var config: ItemIconConfig
## Kantenlänge des Symbols in Pixeln der Basisauflösung. Es ist die Mindestgröße des Controls: Ein
## Container kann es nicht kleiner machen.
@export var icon_size_px: int = 32:
	set(new_size):
		icon_size_px = new_size
		custom_minimum_size = Vector2(new_size, new_size)
		if is_node_ready():
			_refresh()

var _icon_ref: String = ""
var _is_round: bool = true

@onready var _picture: TextureRect = %Picture
@onready var _placeholder: Panel = %Placeholder


func _ready() -> void:
	_refresh()


## Zeigt dieses Item. Ausrüstung bekommt den quadratischen Platzhalter, ein Rohstoff den runden,
## solange `is_forced_square` nicht gesetzt ist.
func show_item(item: ItemDef, is_forced_square: bool = false) -> void:
	_icon_ref = item.icon_ref
	_is_round = not (is_forced_square or item is GridEquipmentItemDef)
	_refresh()


func set_icon_size(new_size_px: int) -> void:
	icon_size_px = new_size_px


func _refresh() -> void:
	var texture := config.get_texture(_icon_ref)
	var icon_def := config.get_icon(_icon_ref)
	# Formbilder sind weich gezeichnet und größer als das Symbol; Pixel-Art bleibt scharf. Beide
	# werden mit festem Seitenverhältnis ins Quadrat eingepasst.
	_picture.texture_filter = (
		CanvasItem.TEXTURE_FILTER_LINEAR
		if icon_def != null and icon_def.spans_shape
		else CanvasItem.TEXTURE_FILTER_NEAREST
	)
	_picture.texture = texture
	_picture.visible = texture != null
	_placeholder.visible = texture == null
	if texture == null:
		_placeholder.add_theme_stylebox_override("panel", _build_placeholder_style())


func _build_placeholder_style() -> StyleBoxFlat:
	var placeholder_style := StyleBoxFlat.new()
	placeholder_style.bg_color = config.get_placeholder_color(_icon_ref)
	placeholder_style.border_color = config.border_color
	placeholder_style.set_border_width_all(config.border_width_px)
	# Ein Radius von mindestens der halben Kantenlänge macht aus dem Quadrat einen Kreis (Godot
	# kürzt ihn auf die Hälfte der Seite).
	var corner_radius_px := maxi(icon_size_px, 1) if _is_round else config.square_corner_radius_px
	placeholder_style.set_corner_radius_all(corner_radius_px)
	return placeholder_style
