class_name LootFallbackCircle
extends Node2D
## Der Ersatzkreis eines Items ohne Bild (`fallbackCircle` der `ItemDropLootConfig`).

var radius: float = 0.0
var color: Color = Color.WHITE


func setup(circle_radius: float, circle_color: Color) -> void:
	radius = circle_radius
	color = circle_color
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
