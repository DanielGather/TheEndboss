class_name ArtworkCraftedPopup
extends PopupPanel
## Das Pop-up nach dem Herstellen eines Kunstwerks (PRD Crafting-Qualität 7.3): in der Mitte des
## Bildschirms, mit großem Symbol, Rand und Glanz in Gold, dem Namen "Kupferring – Kunstwerk", den
## Werten (schon mit dem Bonus der Stufe) und dem Effekt mit Erklärung. Ein Klick, Esc oder der
## Knopf schließen es. Der Baustein kennt den `GameState` nicht: Das Juwelier-Fenster gibt ihm Item,
## Werte und den `QualityLook`; Texte und Maße stehen in der `QualityConfig`.

@onready var _column: VBoxContainer = %Column
@onready var _icon: ItemIcon = %Icon
@onready var _title_label: Label = %TitleLabel
@onready var _stat_list: ItemStatList = %StatList
@onready var _lines: VBoxContainer = %Lines
@onready var _close_button: Button = %CloseButton
@onready var _close_hint_label: Label = %CloseHintLabel


func _ready() -> void:
	_column.mouse_filter = Control.MOUSE_FILTER_STOP
	_column.gui_input.connect(_on_column_gui_input)
	_close_button.pressed.connect(hide)


## Zeigt dieses Kunstwerk in der Mitte des Bildschirms. `item_stats` sind die Werte mit dem Bonus
## der Stufe, `look` liefert Farbe und die Zeilen (Stufe, Effekt-Name, Erklärung).
func show_artwork(
	item: GridEquipmentItemDef, item_stats: StatBlock, look: QualityLook, config: QualityConfig
) -> void:
	_icon.set_icon_size(config.artwork_popup_icon_size_px)
	_icon.show_item(item)
	_title_label.text = config.artwork_popup_title_format.format(
		{"item": item.display_name, "quality": config.get_tier_def(look.tier).display_name}
	)
	_title_label.add_theme_color_override(&"font_color", look.color)
	_stat_list.show_stats(item_stats)
	_show_lines(look)
	_close_button.text = config.artwork_popup_close_text
	_close_hint_label.text = config.artwork_popup_close_hint
	_apply_border(look.color, config)
	popup_centered()
	_close_button.grab_focus()


func _show_lines(look: QualityLook) -> void:
	for old_line in _lines.get_children():
		_lines.remove_child(old_line)
		old_line.queue_free()
	for line_text in look.lines:
		var line_label := Label.new()
		line_label.text = line_text
		line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_lines.add_child(line_label)


## Goldrand und Glanz: der Rahmen des Fensters, nur in der Farbe der Stufe.
func _apply_border(border_color: Color, config: QualityConfig) -> void:
	var base_style := get_theme_stylebox(&"panel")
	var style := StyleBoxFlat.new()
	if base_style is StyleBoxFlat:
		style = base_style.duplicate() as StyleBoxFlat
	style.border_color = border_color
	style.set_border_width_all(config.artwork_popup_border_width_px)
	style.shadow_color = Color(border_color, config.artwork_glow_alpha)
	style.shadow_size = config.artwork_popup_glow_size_px
	add_theme_stylebox_override(&"panel", style)


func _on_column_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		hide()
