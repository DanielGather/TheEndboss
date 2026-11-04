class_name FirestormView
extends Node2D
## Der Feuersturm (PRD Fähigkeiten-Upgrades 9, Optik): ein drehender Bodenring, kreisende Flammen
## und Glut, die in einer Spirale nach innen zieht; beim Puls dehnt sich alles aus, und am Höhepunkt
## gibt es einen hellen Lichtkreis und ein kurzes Wackeln (`shake_requested`). Alles wird aus
## Kreisen und Bögen gezeichnet, ohne Grafik-Dateien (Textur des Rings optional), mit niedriger
## Deckkraft und unter den Gegnern (`z_index` der Config), damit Ausweichen möglich bleibt. Nur
## Optik: Wen er trifft, entscheidet `FirestormAbility`.

## Der Puls hat seinen Höhepunkt erreicht: Der Bildschirm soll wackeln.
signal shake_requested(strength_px: float, duration_ms: float)

## Config des Feuersturms (hier gelesen: das Aussehen in `visuals`).
@export var config: FirestormConfig

var _radius_px: float = 0.0
var _scale: float = 1.0
var _time_s: float = 0.0
var _flash_remaining_ms: float = 0.0


func _ready() -> void:
	z_index = config.visuals.z_index
	visible = false


## Zeigt den Wirbel um diese Stelle: Radius, Ausdehnung des Pulses, das Delta der Animation. Am
## Höhepunkt des Pulses (`reached_peak`) blitzt es und wackelt.
func show_storm(
	center: Vector2, radius_px: float, scale_factor: float, delta_ms: float, reached_peak: bool
) -> void:
	position = center
	_radius_px = radius_px
	_scale = scale_factor
	_time_s += delta_ms / 1000.0
	visible = true
	if reached_peak:
		_flash_remaining_ms = config.visuals.pulse_screen_shake_ms
		shake_requested.emit(
			config.visuals.pulse_screen_shake_px, config.visuals.pulse_screen_shake_ms
		)
	else:
		_flash_remaining_ms = maxf(0.0, _flash_remaining_ms - delta_ms)
	queue_redraw()


## Blendet den Wirbel aus (die Fähigkeit ist nicht mehr da).
func hide_storm() -> void:
	visible = false


## Der Radius, mit dem der Wirbel gerade gezeichnet wird (zum Prüfen).
func get_drawn_radius() -> float:
	return _radius_px * _scale


## Leuchtet der Lichtkreis des Pulses gerade? (zum Prüfen)
func is_flash_visible() -> bool:
	return _flash_remaining_ms > 0.0


func _draw() -> void:
	var visuals := config.visuals
	var radius := _radius_px * _scale
	if radius <= 0.0:
		return
	AuraDrawing.draw_ring(self, visuals, radius, _time_s)
	AuraDrawing.draw_embers(self, visuals, radius, _time_s)
	AuraDrawing.draw_flames(self, visuals, radius, _time_s)
	if _flash_remaining_ms > 0.0:
		var fade := _flash_remaining_ms / maxf(visuals.pulse_screen_shake_ms, 1.0)
		draw_circle(Vector2.ZERO, radius, Color(1.0, 0.9, 0.7, visuals.pulse_flash_alpha * fade))
