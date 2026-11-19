class_name FrostNovaView
extends Node2D
## Die Warnung der Frostnova (PRD Boss2_Deathknight 3.4): Solange sie warnt, liegt ein Kreis um die
## Stelle des Bosses auf dem Boden. Die Fläche wird mit der Warnung deckender (Alpha der Config mal
## Fortschritt), der Rand ist voll sichtbar. Die Szene führt nur aus: Sie zeigt, was ihr
## `show_nova` sagt. Sie liegt im Ursprung der Arena und fängt keine Klicks (ein `Node2D`).

var _config: FrostNovaConfig = null
var _center: Vector2
var _progress: float = 0.0
var _is_showing: bool = false


## Farben, Radius und Randbreite aus der Config der Frostnova.
func setup(config: FrostNovaConfig) -> void:
	_config = config
	queue_redraw()


## Zeigt die Warnung dieser Frostnova, solange sie warnt; sonst nichts.
func show_nova(nova: FrostNovaAbility) -> void:
	_is_showing = nova.is_busy()
	_center = nova.get_center()
	_progress = nova.get_warning_progress()
	queue_redraw()


func is_showing() -> bool:
	return _is_showing


## Die Farbe, in der die Fläche jetzt gezeichnet wird.
func get_current_color() -> Color:
	var color := _config.fill_color
	return Color(color.r, color.g, color.b, color.a * _progress)


func _draw() -> void:
	if not _is_showing:
		return
	draw_circle(_center, _config.radius, get_current_color())
	draw_arc(_center, _config.radius, 0.0, TAU, 64, _config.edge_color, _config.edge_width)
