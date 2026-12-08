class_name LightningArcDrawing
extends RefCounted
## Gezackte Entladungen der Blitz-Formen (PRD Karten, Builds und Entwicklungen 11, Optik): je
## Entladung ein Halo und ein heller Kern als Linienzug mit Knicken wie beim Kettenblitz. Die Zacken
## springen nicht jedes Bild neu, sondern alle `arc_reroll_ms` (mit „Blitzen verringern“ seltener
## und blasser); dafür kommt der Zufall aus einem festen Startwert je Zeitabschnitt, damit die
## Ansichten ohne eigenen Zufall auskommen. Werte aus dem `FormElementLook`.


## Wie lange eine Entladung gleich bleibt (ms).
static func get_reroll_ms(look: FormElementLook) -> float:
	var factor := look.reduced_reroll_factor if InterfaceService.is_flashing_reduced() else 1.0
	return look.arc_reroll_ms * factor


## Die Deckkraft der Entladungen (1, mit „Blitzen verringern“ weniger).
static func get_alpha(look: FormElementLook) -> float:
	return look.reduced_alpha_factor if InterfaceService.is_flashing_reduced() else 1.0


## Die Knicke einer Entladung von `from` nach `to`: gleichmäßig verteilt, in der Mitte am weitesten
## ausgeschlagen (wie `ChainLightningBolt.jag`).
static func jag(
	from: Vector2, to: Vector2, look: FormElementLook, rng: RandomNumberGenerator
) -> PackedVector2Array:
	var steps := maxi(1, ceili(from.distance_to(to) / look.arc_jag_spacing_px))
	var across := (to - from).orthogonal().normalized()
	var points := PackedVector2Array()
	for index in steps + 1:
		var along := float(index) / steps
		var sway := 0.0
		if index > 0 and index < steps:
			sway = rng.randf_range(-1.0, 1.0) * look.arc_jag_amplitude_px * sin(PI * along)
		points.append(from.lerp(to, along) + across * sway)
	return points


## Eine Entladung mit Halo und Kern; `width_scale` macht sie breiter (Einschlag aus der Wolke).
static func draw_bolt(
	canvas: CanvasItem,
	points: PackedVector2Array,
	look: FormElementLook,
	alpha: float,
	width_scale: float = 1.0
) -> void:
	if points.size() < 2 or alpha <= 0.0:
		return
	var halo := look.arc_halo_color
	halo.a *= alpha
	var core := look.arc_core_color
	core.a *= alpha
	canvas.draw_polyline(points, halo, look.arc_halo_width_px * width_scale, true)
	canvas.draw_polyline(points, core, look.arc_core_width_px * width_scale, true)


## `count` Entladungen am Rand eines Kreises, je von einem Randpunkt zu einem weiteren (Bogen
## `rim_arc_span_deg`); sie springen mit der Zeit `time_ms` auf neue Stellen.
static func draw_rim_arcs(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	count: int,
	time_ms: float,
	look: FormElementLook
) -> void:
	if radius <= 0.0 or count <= 0:
		return
	var rng := RandomNumberGenerator.new()
	var epoch := floori(time_ms / get_reroll_ms(look))
	for arc_index in count:
		rng.seed = hash(Vector2i(epoch, arc_index))
		var start := rng.randf() * TAU
		var span := deg_to_rad(look.rim_arc_span_deg) * rng.randf_range(0.6, 1.0)
		var from := center + Vector2.from_angle(start) * radius
		var to := center + Vector2.from_angle(start + span) * radius
		draw_bolt(canvas, jag(from, to, look, rng), look, get_alpha(look))


## `count` Entladungen, die zwischen zwei Radien nach außen zucken (Welle, Spannungsfeld).
static func draw_radial_arcs(
	canvas: CanvasItem,
	center: Vector2,
	inner_radius: float,
	outer_radius: float,
	count: int,
	time_ms: float,
	look: FormElementLook,
	alpha: float = 1.0
) -> void:
	if outer_radius <= inner_radius or count <= 0:
		return
	var rng := RandomNumberGenerator.new()
	var epoch := floori(time_ms / get_reroll_ms(look))
	for arc_index in count:
		rng.seed = hash(Vector2i(epoch, arc_index + 977))
		var direction := Vector2.from_angle(rng.randf() * TAU)
		var from := center + direction * inner_radius
		var to := center + direction * outer_radius
		draw_bolt(canvas, jag(from, to, look, rng), look, alpha * get_alpha(look))


## Ein gezackter Ring (Front der Donnerwelle): je Knick ein etwas anderer Radius.
static func draw_jagged_ring(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	time_ms: float,
	look: FormElementLook,
	alpha: float
) -> void:
	if radius <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(floori(time_ms / get_reroll_ms(look)), 31))
	var steps := maxi(12, ceili(TAU * radius / look.arc_jag_spacing_px))
	var points := PackedVector2Array()
	for step in steps + 1:
		var sway := 0.0 if step == steps else rng.randf_range(-1.0, 1.0) * look.arc_jag_amplitude_px
		points.append(center + Vector2.from_angle(TAU * step / steps) * (radius + sway))
	points[steps] = points[0]
	draw_bolt(canvas, points, look, alpha * get_alpha(look), look.front_width_scale)
