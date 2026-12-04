class_name RuneListRow
extends Button
## Eine Zeile im Fenster „Rune wählen“ (`RunePicker`): Bild, Name mit Stufe und Anzahl, darunter
## die Wirkung. Ein Klick meldet sich über `pressed` (das Fenster setzt die Rune in den Platz).

const ICON_SHARE: float = 0.6
const ICON_LEFT_PX: float = 10.0

var _item: ItemDef = null
var _rune_icon: RuneIcon = null
## Wirkt die Rune mit der Fertigkeit des Stabs? Sonst ist ihr Bild abgeblendet, der Text bleibt
## gut lesbar.
var _fits: bool = true


## Zeigt diese Rune (ein Stapel oder eine verderbte Rune) mit diesem Text ("Durchbohren (Stufe 2)
## ×3", darunter die Wirkung) in einer Zeile dieser Höhe; eine verderbte mit dem Zeichen ihres
## Zusatzbonus `bonus`.
func show_rune(
	item: ItemDef, row_text: String, row_height_px: float, bonus: CorruptionBonusDef = null
) -> void:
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
	_rune_icon = RuneIcon.new()
	add_child(_rune_icon)
	_rune_icon.show_rune(item, icon_size, bonus)
	_rune_icon.position = Vector2(ICON_LEFT_PX, (row_height_px - icon_size) / 2.0)


## Wirkt die Rune mit der Fertigkeit des Stabs nicht, wird ihr Bild auf `dim_alpha` abgeblendet (PRD
## Kettenblitz/Pulsschlag 4.4); der Grund steht im Text der Zeile. Nach `show_rune` aufrufen.
func show_fitting(fits: bool, dim_alpha: float) -> void:
	_fits = fits
	_rune_icon.modulate.a = 1.0 if fits else dim_alpha


func is_fitting() -> bool:
	return _fits


func get_rune_item_id() -> String:
	return _item.id
