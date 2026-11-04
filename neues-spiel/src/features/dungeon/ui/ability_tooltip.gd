class_name AbilityTooltip
extends VBoxContainer
## Der Infokasten einer Fähigkeit am Zeiger (neu, ohne Vorbild in der Referenz): Name, Beschreibung
## und darunter alle Werte, die sie gerade hat (Schaden, Abklingzeit, Krit, Radius, ...), eine Zeile
## je Wert. Die Zeilen baut `AbilityListUiConfig.build_detail_lines`; der Baustein zeigt sie nur.
##
## Godot setzt ihn als Tooltip ein (`AbilityListEntry._make_custom_tooltip`) und legt ihn in ein
## Popup mit der Theme-Variante `TooltipPanel`. Er rechnet nichts und kennt weder Spiel noch Welt.

var _info: AbilityInfo = null
var _config: AbilityListUiConfig = null

@onready var _name_label: Label = %NameLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _hint_label: Label = %HintLabel
@onready var _lines: VBoxContainer = %Lines


func _ready() -> void:
	_refresh()


## Zeigt diese Fähigkeit mit ihren Werten. Darf vor dem Einhängen aufgerufen werden.
func show_info(info: AbilityInfo, config: AbilityListUiConfig) -> void:
	_info = info
	_config = config
	if is_node_ready():
		_refresh()


## Die Zeilen mit Werten, wie sie zu sehen sind.
func get_line_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for line in _lines.get_children():
		texts.append((line as Label).text)
	return texts


func _refresh() -> void:
	if _info == null or _config == null:
		return
	var display := _config.get_display(_info.ability_id)
	_name_label.text = display.display_name
	_name_label.add_theme_color_override(&"font_color", display.color)
	_description_label.text = display.description
	_hint_label.text = _config.format_upgrade_hint(display)
	for old_line in _lines.get_children():
		_lines.remove_child(old_line)
		old_line.queue_free()
	for line_text in _config.build_detail_lines(_info):
		var line := Label.new()
		line.text = line_text
		_lines.add_child(line)
