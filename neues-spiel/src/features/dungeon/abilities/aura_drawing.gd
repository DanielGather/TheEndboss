class_name AuraDrawing
extends RefCounted
## Die gemeinsame Optik der Flächen-Fähigkeiten (Feuersturm und Flammenmantel): ein drehender
## Bodenring, kreisende Flammen und Glut, die in einer Spirale nach innen zieht. Alles wird aus
## Kreisen und Bögen auf den Knoten gezeichnet, ohne Grafik-Dateien (Textur des Rings optional).
## Die Werte stehen in `FirestormVisuals`; `time_s` ist die Laufzeit der Animation.


## Der Bodenring: Textur, wenn gesetzt, sonst ein Ring aus Bögen; er dreht sich, seine Helligkeit
## pulsiert leicht.
static func draw_ring(
	canvas: CanvasItem, visuals: FirestormVisuals, radius: float, time_s: float
) -> void:
	var pulse := 1.0 + visuals.ring_brightness_pulse * sin(time_s * TAU)
	var ring_color := Color(visuals.ring_color * pulse, visuals.ring_alpha)
	var rotation_rad := deg_to_rad(visuals.ring_rotation_deg_per_sec) * time_s
	canvas.draw_set_transform(Vector2.ZERO, rotation_rad)
	if visuals.ring_texture != null:
		var edge := radius * 2.0
		canvas.draw_texture_rect(
			visuals.ring_texture, Rect2(-radius, -radius, edge, edge), false, ring_color
		)
	else:
		canvas.draw_circle(Vector2.ZERO, radius, Color(ring_color, ring_color.a * 0.25))
		for segment in 4:
			var start := segment * TAU / 4.0
			canvas.draw_arc(
				Vector2.ZERO,
				radius,
				start,
				start + TAU / 6.0,
				12,
				ring_color,
				visuals.ring_thickness_px,
				true
			)
	canvas.draw_set_transform(Vector2.ZERO, 0.0)


## Die Flammen laufen auf einer Kreisbahn knapp innerhalb des Rings.
static func draw_flames(
	canvas: CanvasItem, visuals: FirestormVisuals, radius: float, time_s: float
) -> void:
	if visuals.flame_count <= 0:
		return
	var orbit_rad := deg_to_rad(visuals.flame_orbit_deg_per_sec) * time_s
	for flame_index in visuals.flame_count:
		var angle := orbit_rad + TAU * flame_index / visuals.flame_count
		var flame_position := Vector2.from_angle(angle) * radius * 0.85
		canvas.draw_circle(flame_position, visuals.flame_size_px, Color(visuals.flame_color, 0.8))
		canvas.draw_circle(
			flame_position,
			visuals.flame_size_px * 0.5,
			Color(visuals.flame_color.lightened(0.5), 0.9)
		)


## Glut zieht in einer Spirale von außen nach innen und färbt sich von Gelb nach Dunkelrot.
static func draw_embers(
	canvas: CanvasItem, visuals: FirestormVisuals, radius: float, time_s: float
) -> void:
	for ember_index in visuals.ember_amount:
		var phase := fposmod(
			time_s / visuals.ember_lifetime_sec + float(ember_index) / visuals.ember_amount, 1.0
		)
		var angle := TAU * (ember_index * 0.618 + visuals.ember_orbit_velocity * time_s)
		var ember_position := Vector2.from_angle(angle) * radius * (1.0 - phase)
		var ember_color := visuals.ember_start_color.lerp(visuals.ember_end_color, phase)
		ember_color.a = 1.0 - phase * phase
		canvas.draw_circle(ember_position, visuals.ember_size_px, ember_color)
