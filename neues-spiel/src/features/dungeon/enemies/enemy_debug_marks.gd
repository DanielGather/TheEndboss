class_name EnemyDebugMarks
extends Node2D
## Die Zeichenfläche des Hitbox-Debugs eines Gegners: ein Kind der Ansicht, das über allem liegt
## (`z_as_relative` aus, in der Szene gesetzt; in der Referenz zIndex 3000), damit andere Gegner die
## Marken nicht verdecken. Was gezeichnet wird, sagt die Ansicht (`EnemyView.draw_debug`).

## Die Ansicht, deren Marken hier gezeichnet werden.
var view: EnemyView = null


func _draw() -> void:
	if view != null:
		view.draw_debug(self)
