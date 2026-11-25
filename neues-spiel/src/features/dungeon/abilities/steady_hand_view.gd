class_name SteadyHandView
extends Node2D
## Das Zeichen über der Lebensleiste, solange das Talent Ruhige Hand wirkt: Symbol mit Ring und
## Schein. `position` ist die Körpermitte der Figur. Zeichnet nur.

## Wie fein der Ring gezeichnet wird (Zahl der Streckenstücke; reine Zeichen-Auflösung).
const ARC_POINT_COUNT: int = 40

var _config: SteadyHandViewConfig = null


func setup(view_config: SteadyHandViewConfig) -> void:
	_config = view_config
	z_as_relative = false
	z_index = _config.z_index
	visible = false
	queue_redraw()


func _draw() -> void:
	if _config == null:
		return
	var center := Vector2(0.0, -_config.offset_y)
	draw_circle(center, _config.glow_radius_px, _config.glow_color)
	var radius := _config.glow_radius_px
	draw_arc(
		center, radius, 0.0, TAU, ARC_POINT_COUNT, _config.ring_color, _config.ring_width_px, true
	)
	var icon_rect := Rect2(center, Vector2.ZERO).grow(_config.icon_size_px / 2.0)
	draw_texture_rect(_config.icon_texture, icon_rect, false)
