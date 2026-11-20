class_name ConsumableIcon
extends Control
## Das Symbol eines Verbrauchsguts (PRD_Verbrauchsgueter_Verbannen 10): sein Bild, oder solange es
## keins gibt, ein gezeichneter Platzhalter (Würfel, Siegel, Funke) in seiner Farbe. Größe über
## `custom_minimum_size`.

## Anteil der Fläche, den der Platzhalter füllt (Rand ringsum).
const PLACEHOLDER_SHARE: float = 0.8

var _consumable: ConsumableDef = null


func setup(consumable: ConsumableDef, size_px: int) -> void:
	_consumable = consumable
	custom_minimum_size = Vector2.ONE * size_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	if _consumable == null:
		return
	if _consumable.icon != null:
		draw_texture_rect(_consumable.icon, Rect2(Vector2.ZERO, size), false)
		return
	var center := size / 2.0
	var radius := minf(size.x, size.y) * PLACEHOLDER_SHARE / 2.0
	var color := _consumable.placeholder_color
	match _consumable.placeholder_shape:
		ConsumableDef.PlaceholderShape.DICE:
			draw_rect(Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), color)
			var pip := radius * 0.18
			var dark := color.darkened(0.7)
			for offset: Vector2 in [Vector2(-0.5, -0.5), Vector2.ZERO, Vector2(0.5, 0.5)]:
				draw_circle(center + offset * radius, pip, dark)
		ConsumableDef.PlaceholderShape.SEAL:
			draw_circle(center, radius, color)
			draw_circle(center, radius * 0.6, color.darkened(0.35))
		ConsumableDef.PlaceholderShape.SPARK:
			var points := PackedVector2Array()
			for corner in 8:
				var length := radius if corner % 2 == 0 else radius * 0.4
				points.append(center + Vector2.from_angle(corner * TAU / 8.0 - PI / 2.0) * length)
			draw_colored_polygon(points, color)
