class_name OverheadAnnouncement
extends Label
## Zeigt die Ansage über dem Kopf der Figur statt oben am Rand (Wunsch von Daniel, 25.11.2026). Text
## und Dauer bestimmt die `BossArena`.

## Schriftgröße und Abstände.
@export var config: ArchivistUiConfig
## Die Spielfigur.
@export var player: Node2D


func _ready() -> void:
	top_level = true
	add_theme_font_size_override(&"font_size", config.announcement_font_size)


func _process(_delta: float) -> void:
	if visible:
		_follow_player()


## Mitte unten über dem Kopf, ganz auf dem Bildschirm.
func _follow_player() -> void:
	reset_size()
	var to_layer := get_canvas_layer_node().get_final_transform().affine_inverse()
	var anchor := (
		player.get_global_transform_with_canvas() * Vector2(0.0, -config.announcement_offset)
	)
	var corner := to_layer * anchor - Vector2(size.x / 2.0, size.y)
	var screen := (to_layer * get_viewport_rect()).grow(-config.announcement_margin)
	global_position = corner.clamp(screen.position, (screen.end - size).max(screen.position))
