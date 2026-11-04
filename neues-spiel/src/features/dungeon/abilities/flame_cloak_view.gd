class_name FlameCloakView
extends Node2D
## Die Aura des Flammenmantels (FlameCloakController.ts in TheIdle): eine Fläche um die Figur mit
## dem Radius der effektiven Werte (er wächst mit "größerer Radius"), mit drehendem Ring, kreisenden
## Flammen und Glut nach innen wie beim Feuersturm (`AuraDrawing`); Farbe, Deckkraft und Aussehen
## aus der Config. Sie liegt unter der Figur (`z_index` der Config, negativ), damit die Figur
## sichtbar über ihr steht. Nur Optik: Wen ein Tick trifft, entscheidet `AreaPulseAbility`.

## Farbe, Deckkraft und Tiefe der Aura.
@export var config: FlameCloakConfig

var _radius: float = 0.0
var _time_s: float = 0.0


func _ready() -> void:
	z_index = config.z_index
	visible = false


## Zeigt die Aura um diese Stelle mit diesem Radius; `delta_ms` treibt die Animation.
func show_aura(center: Vector2, radius: float, delta_ms: float = 0.0) -> void:
	position = center
	_radius = radius
	_time_s += delta_ms / 1000.0
	visible = true
	queue_redraw()


func get_radius() -> float:
	return _radius


## Die Füllfarbe (Farbe der Config mit ihrer Deckkraft).
func get_fill_color() -> Color:
	var fill := config.color
	fill.a = config.alpha
	return fill


func _draw() -> void:
	draw_circle(Vector2.ZERO, _radius, get_fill_color())
	AuraDrawing.draw_ring(self, config.visuals, _radius, _time_s)
	AuraDrawing.draw_embers(self, config.visuals, _radius, _time_s)
	AuraDrawing.draw_flames(self, config.visuals, _radius, _time_s)
