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
	_draw_ring(visuals, radius)
	_draw_embers(visuals, radius)
	_draw_flames(visuals, radius)
	if _flash_remaining_ms > 0.0:
		var fade := _flash_remaining_ms / maxf(visuals.pulse_screen_shake_ms, 1.0)
		draw_circle(Vector2.ZERO, radius, Color(1.0, 0.9, 0.7, visuals.pulse_flash_alpha * fade))


## Der Bodenring: Textur, wenn gesetzt, sonst ein Ring aus Bögen; er dreht sich, seine Helligkeit
## pulsiert leicht.
func _draw_ring(visuals: FirestormVisuals, radius: float) -> void:
	var pulse := 1.0 + visuals.ring_brightness_pulse * sin(_time_s * TAU)
	var ring_color := Color(visuals.ring_color * pulse, visuals.ring_alpha)
	var rotation_rad := deg_to_rad(visuals.ring_rotation_deg_per_sec) * _time_s
	draw_set_transform(Vector2.ZERO, rotation_rad)
	if visuals.ring_texture != null:
		var edge := radius * 2.0
		draw_texture_rect(
			visuals.ring_texture, Rect2(-radius, -radius, edge, edge), false, ring_color
		)
	else:
		draw_circle(Vector2.ZERO, radius, Color(ring_color, ring_color.a * 0.25))
		for segment in 4:
			var start := segment * TAU / 4.0
			draw_arc(
				Vector2.ZERO,
				radius,
				start,
				start + TAU / 6.0,
				12,
				ring_color,
				visuals.ring_thickness_px,
				true
			)
	draw_set_transform(Vector2.ZERO, 0.0)


## Die Flammen laufen auf einer Kreisbahn knapp innerhalb des Rings.
func _draw_flames(visuals: FirestormVisuals, radius: float) -> void:
	if visuals.flame_count <= 0:
		return
	var orbit_rad := deg_to_rad(visuals.flame_orbit_deg_per_sec) * _time_s
	for flame_index in visuals.flame_count:
		var angle := orbit_rad + TAU * flame_index / visuals.flame_count
		var flame_position := Vector2.from_angle(angle) * radius * 0.85
		draw_circle(flame_position, visuals.flame_size_px, Color(visuals.flame_color, 0.8))
		draw_circle(
			flame_position,
			visuals.flame_size_px * 0.5,
			Color(visuals.flame_color.lightened(0.5), 0.9)
		)


## Glut zieht in einer Spirale von außen nach innen und färbt sich von Gelb nach Dunkelrot.
func _draw_embers(visuals: FirestormVisuals, radius: float) -> void:
	for ember_index in visuals.ember_amount:
		var phase := fposmod(
			_time_s / visuals.ember_lifetime_sec + float(ember_index) / visuals.ember_amount, 1.0
		)
		var angle := TAU * (ember_index * 0.618 + visuals.ember_orbit_velocity * _time_s)
		var ember_position := Vector2.from_angle(angle) * radius * (1.0 - phase)
		var ember_color := visuals.ember_start_color.lerp(visuals.ember_end_color, phase)
		ember_color.a = 1.0 - phase * phase
		draw_circle(ember_position, visuals.ember_size_px, ember_color)
