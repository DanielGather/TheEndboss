class_name IceCrystalDrawing
extends RefCounted
## Eis der Frost-Formen (PRD Karten, Builds und Entwicklungen 11, Optik): Eiszacken mit kaltem
## Schein, hellem Kern und einem Glanzpunkt an der Spitze, Eisbrocken für den Hagel, Scherben beim
## Einschlag und glitzernder Reif. Die Zacken drehen sich langsam mit der Zeit; der Zufall kommt aus
## festen Startwerten, damit die Ansichten ohne eigenen Zufall auskommen. Mit „Blitzen verringern“
## glitzert der Reif seltener und blasser. Werte aus dem `FormElementLook`.


## Eine Eiszacke: vom Fuß `base` in Richtung `direction`, `length` lang und am Fuß `width` breit.
static func draw_spike(
	canvas: CanvasItem,
	base: Vector2,
	direction: Vector2,
	length: float,
	width: float,
	look: FormElementLook,
	alpha: float
) -> void:
	if length <= 0.0 or alpha <= 0.0:
		return
	var along := direction.normalized()
	var across := along.orthogonal() * width * 0.5
	var tip := base + along * length
	var halo := look.crystal_halo_color
	halo.a *= alpha
	var core := look.crystal_core_color
	core.a *= alpha
	var glint := look.crystal_glint_color
	glint.a *= alpha
	var spread := across * look.crystal_halo_scale
	canvas.draw_colored_polygon(
		PackedVector2Array([base - spread, tip + along * width * 0.4, base + spread]), halo
	)
	canvas.draw_colored_polygon(PackedVector2Array([base - across, tip, base + across]), core)
	canvas.draw_line(base, tip, glint, maxf(1.0, width * 0.18), true)
	canvas.draw_circle(tip, maxf(1.0, width * 0.22), glint)


## `count` Eiszacken rund um einen Kreis, nach außen gerichtet; sie drehen sich langsam
## (`crystal_spin_deg_per_s`) und sind abwechselnd lang und kurz.
static func draw_rim_spikes(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	count: int,
	time_ms: float,
	look: FormElementLook,
	alpha: float = 1.0
) -> void:
	if radius <= 0.0 or count <= 0:
		return
	var spin := deg_to_rad(look.crystal_spin_deg_per_s) * time_ms / 1000.0
	for index in count:
		var angle := TAU * index / count + spin
		var direction := Vector2.from_angle(angle)
		var length := look.crystal_length_px * (1.0 if index % 2 == 0 else 0.6)
		var base := center + direction * (radius - length * 0.35)
		draw_spike(canvas, base, direction, length, look.crystal_width_px, look, alpha)


## Ein Ring aus Eiszacken (Front der Eiswelle): je `crystal_spacing_px` eine Zacke nach außen.
static func draw_spike_ring(
	canvas: CanvasItem, center: Vector2, radius: float, look: FormElementLook, alpha: float
) -> void:
	if radius <= 0.0:
		return
	var count := maxi(12, ceili(TAU * radius / look.crystal_spacing_px))
	for index in count:
		var direction := Vector2.from_angle(TAU * index / count)
		var wobble := 0.65 + 0.35 * absf(sin(index * 2.399))
		var length := look.crystal_length_px * wobble
		draw_spike(
			canvas,
			center + direction * (radius - length * 0.5),
			direction,
			length,
			look.crystal_width_px,
			look,
			alpha
		)


## Ein Eisbrocken (Hagel): ein unregelmäßiges Sechseck mit Schein, Kern und Glanzkante.
static func draw_chunk(
	canvas: CanvasItem, at: Vector2, radius: float, spin: float, look: FormElementLook
) -> void:
	if radius <= 0.0:
		return
	var outline := PackedVector2Array()
	var inner := PackedVector2Array()
	for corner in 6:
		var reach := 0.8 + 0.2 * absf(sin(corner * 1.7 + 0.3))
		var direction := Vector2.from_angle(spin + TAU * corner / 6.0)
		outline.append(at + direction * radius * reach * look.crystal_halo_scale)
		inner.append(at + direction * radius * reach)
	canvas.draw_colored_polygon(outline, look.crystal_halo_color)
	canvas.draw_colored_polygon(inner, look.crystal_core_color)
	canvas.draw_line(inner[0], inner[2], look.crystal_glint_color, maxf(1.0, radius * 0.12), true)


## Scherben beim Einschlag: `shatter_shard_count` Zacken fliegen nach außen und verblassen
## (`progress` 0 bis 1).
static func draw_shatter(
	canvas: CanvasItem, at: Vector2, radius: float, progress: float, look: FormElementLook
) -> void:
	if progress >= 1.0 or radius <= 0.0:
		return
	var eased := 1.0 - (1.0 - progress) * (1.0 - progress)
	for index in look.shatter_shard_count:
		var direction := Vector2.from_angle(TAU * index / look.shatter_shard_count + at.x * 0.01)
		var reach := radius * (0.2 + 0.9 * eased) * (0.7 + 0.3 * absf(sin(index * 3.1)))
		draw_spike(
			canvas,
			at + direction * reach,
			direction,
			look.crystal_length_px * 0.7 * (1.0 - progress),
			look.crystal_width_px * 0.8,
			look,
			1.0 - progress
		)


## Glitzernder Reif in einer Kreisfläche: `count` kleine Sterne, die nacheinander aufblitzen.
static func draw_sparkles(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	count: int,
	time_ms: float,
	look: FormElementLook,
	alpha: float = 1.0
) -> void:
	if radius <= 0.0 or count <= 0:
		return
	var reduced := InterfaceService.is_flashing_reduced()
	var rate := look.sparkle_hz / (look.reduced_reroll_factor if reduced else 1.0)
	var strength := alpha * (look.reduced_alpha_factor if reduced else 1.0)
	for index in count:
		var seed_value := fposmod(sin(index * 12.9898 + center.x * 0.001) * 43758.5453, 1.0)
		var phase := fposmod(time_ms / 1000.0 * rate + seed_value, 1.0)
		var twinkle := maxf(0.0, sin(phase * PI))
		if twinkle <= 0.05:
			continue
		var angle := TAU * fposmod(seed_value * 7.31, 1.0)
		var at := center + Vector2.from_angle(angle) * radius * sqrt(fposmod(seed_value * 3.7, 1.0))
		var size := look.sparkle_size_px * twinkle
		var color := look.crystal_glint_color
		color.a *= strength * twinkle
		canvas.draw_line(at - Vector2(size, 0.0), at + Vector2(size, 0.0), color, 1.5, true)
		canvas.draw_line(at - Vector2(0.0, size), at + Vector2(0.0, size), color, 1.5, true)
