class_name FirestormView
extends Node2D
## Der Feuersturm (PRD Fähigkeiten-Upgrades 9, Optik): ein drehender Bodenring, kreisende Flammen
## und Glut, die in einer Spirale nach innen zieht; beim Puls dehnt sich alles aus, und am Höhepunkt
## gibt es einen hellen Lichtkreis und ein kurzes Wackeln (`shake_requested`). Alles wird aus
## Kreisen und Bögen gezeichnet, ohne Grafik-Dateien (Textur des Rings optional), mit niedriger
## Deckkraft und unter den Gegnern (`z_index` der Config), damit Ausweichen möglich bleibt. Nur
## Optik: Wen er trifft, entscheidet `FirestormAbility`. Mit Blitz (Gewittersturm, `use_look`) in
## den Farben des Blitzes, mit Entladungen am Rand.

## Der Puls hat seinen Höhepunkt erreicht: Der Bildschirm soll wackeln.
signal shake_requested(strength_px: float, duration_ms: float)

## Config des Feuersturms (hier gelesen: das Aussehen in `visuals`).
@export var config: FirestormConfig

var _radius_px: float = 0.0
var _scale: float = 1.0
var _time_s: float = 0.0
var _flash_remaining_ms: float = 0.0
var _look: FormElementLook = null


func _ready() -> void:
	z_index = config.visuals.z_index
	visible = false


## Ab jetzt in diesem Element (`null` = Feuer, die Werte der Config).
func use_look(look: FormElementLook) -> void:
	_look = look
	queue_redraw()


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
	var visuals := config.visuals if _look == null else _look.storm_visuals
	var radius := _radius_px * _scale
	if radius <= 0.0:
		return
	AuraDrawing.draw_ring(self, visuals, radius, _time_s)
	AuraDrawing.draw_embers(self, visuals, radius, _time_s)
	AuraDrawing.draw_flames(self, visuals, radius, _time_s)
	if _look != null and _look.style == FormElementLook.Style.LIGHTNING:
		LightningArcDrawing.draw_rim_arcs(
			self, Vector2.ZERO, radius, _look.storm_arc_count, _time_s * 1000.0, _look
		)
	elif _look != null:
		IceCrystalDrawing.draw_sparkles(
			self, Vector2.ZERO, radius, _look.sparkle_count, _time_s * 1000.0, _look
		)
		IceCrystalDrawing.draw_rim_spikes(
			self, Vector2.ZERO, radius, _look.storm_crystal_count, _time_s * 1000.0, _look
		)
	if _flash_remaining_ms > 0.0:
		var fade := _flash_remaining_ms / maxf(visuals.pulse_screen_shake_ms, 1.0)
		var flash := Color(1.0, 0.9, 0.7) if _look == null else _look.storm_flash_color
		draw_circle(Vector2.ZERO, radius, Color(flash, visuals.pulse_flash_alpha * fade))
