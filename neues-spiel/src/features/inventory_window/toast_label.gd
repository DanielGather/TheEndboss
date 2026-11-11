class_name ToastLabel
extends PanelContainer
## Eine Kurzmeldung unten in der Mitte (PRD Inventar 3.5), z. B. "→ Erzbeutel" oder "Lager voll!".
## Sie bleibt `toast_duration_s` stehen und blendet dann aus; eine neue Meldung ersetzt die alte.
## Dauer und Abstand stehen in der `InventoryGridUiConfig`. Die Meldung nimmt keine Mausklicks an.

## Dauer, Ausblenden und Abstand zum unteren Rand.
@export var ui_config: InventoryGridUiConfig

var _fade_tween: Tween = null

@onready var _message_label: Label = %MessageLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -float(ui_config.toast_bottom_margin_px)


## Zeigt die Meldung; leerer Text zeigt nichts.
func show_message(message: String) -> void:
	if message.is_empty():
		return
	if _fade_tween != null:
		_fade_tween.kill()
	_message_label.text = message
	reset_size()
	modulate.a = 1.0
	visible = true
	_fade_tween = create_tween()
	_fade_tween.tween_interval(ui_config.toast_duration_s)
	_fade_tween.tween_property(self, "modulate:a", 0.0, ui_config.toast_fade_s)
	_fade_tween.tween_callback(hide)


## Die Meldung, die gerade zu sehen ist (leer, wenn keine).
func get_message() -> String:
	return _message_label.text if visible else ""
