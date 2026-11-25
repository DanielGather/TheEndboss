class_name EnrageView
extends Node2D
## Warnt vor der Wut des Archivars (PRD Boss4_Archivar, Abschnitte 5.10 und 9): Ein goldener Rand
## wird dicker, oben läuft die Zeit ab.

var _config: ArchivistDarknessVisualConfig = null
var _share: float = 0.0
var _area: Rect2 = Rect2()

@onready var _time_label: Label = %EnrageTime


func setup(config: ArchivistDarknessVisualConfig) -> void:
	_config = config
	_time_label.add_theme_font_size_override(&"font_size", config.enrage_font_size)
	_time_label.add_theme_color_override(&"font_color", config.enrage_text_color)
	_time_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_time_label.add_theme_constant_override(&"outline_size", config.enrage_outline_size)


## Ein Frame: wie lange es noch dauert; `share` läuft von 0 (Ansage) bis 1 (Wut).
func show_countdown(is_near: bool, remaining_ms: float, share: float, area: Rect2) -> void:
	visible = is_near
	_share = share
	_area = area
	_time_label.text = str(maxi(0, ceili(remaining_ms / 1000.0)))
	# Unter dem Rand, damit beides zu lesen ist.
	_time_label.position = area.position + Vector2(0.0, _config.enrage_width * 1.5)
	_time_label.size.x = area.size.x
	queue_redraw()


func get_time_label() -> Label:
	return _time_label


func _draw() -> void:
	var width := _config.enrage_width * _share
	if width > 0.0:
		draw_rect(_area.grow(-width / 2.0), _config.enrage_color, false, width)
