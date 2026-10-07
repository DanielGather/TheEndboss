class_name AreaTelegraph
extends Node2D
## Die Färbung der ganzen Arena, solange ein Flächenzauber läuft: Eine Fläche über dem Boden, die
## sich mit dem Fortschritt des Zaubers einfärbt (Deckkraft = Alpha der Config mal Fortschritt),
## damit die Spielerin sieht, wie viel Zeit bleibt. Die Szene führt nur aus: Sie zeigt, was ihr
## `show_progress` sagt. Die Ecke links oben liegt im Ursprung der Arena. Sie fängt keine Klicks
## (ein `Node2D`).

var _color: Color = Color.TRANSPARENT
var _progress: float = 0.0
var _arena_size: Vector2 = Vector2.ZERO


## Die Farbe beim fertigen Zauber (das Alpha ist die größte Deckkraft).
func setup(color: Color) -> void:
	_color = color
	queue_redraw()


## Zeigt diesen Fortschritt (0 bis 1, begrenzt) über der Fläche dieser Größe.
func show_progress(progress: float, arena_size: Vector2) -> void:
	_progress = clampf(progress, 0.0, 1.0)
	_arena_size = arena_size
	queue_redraw()


## Die Farbe, in der die Fläche jetzt gezeichnet wird.
func get_current_color() -> Color:
	return Color(_color.r, _color.g, _color.b, _color.a * _progress)


func get_progress() -> float:
	return _progress


func _draw() -> void:
	if _progress <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, _arena_size), get_current_color())
