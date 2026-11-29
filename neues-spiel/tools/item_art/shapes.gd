class_name ItemArtShapes
extends RefCounted
## Geometrie-Bausteine für die Item-Bilder (Vorbild: CFBTS `Shapes`). Alle liefern Punktlisten,
## die der `ItemArtPainter` füllt, schattiert und umrandet.


## Punktliste aus flachen Zahlen: x, y, x, y, ...
static func pts(values: PackedFloat32Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(0, values.size() - 1, 2):
		points.append(Vector2(values[index], values[index + 1]))
	return points


static func ellipse(
	center: Vector2, radius_x: float, radius_y: float, segments: int = 28, turn: float = 0.0
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in segments:
		var angle := TAU * float(index) / segments
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y).rotated(turn))
	return points


static func circle(center: Vector2, radius: float, segments: int = 28) -> PackedVector2Array:
	return ellipse(center, radius, radius, segments)


## Kapsel zwischen zwei Punkten mit einem Radius je Ende.
static func capsule(
	from: Vector2, to: Vector2, radius_from: float, radius_to: float = -1.0, segments: int = 8
) -> PackedVector2Array:
	var end_radius := radius_from if radius_to < 0.0 else radius_to
	var axis := (to - from).normalized()
	if axis == Vector2.ZERO:
		return circle(from, radius_from)
	var base := axis.angle()
	var points := PackedVector2Array()
	for index in segments + 1:
		var turn := base - PI * 0.5 + PI * float(index) / segments
		points.append(to + Vector2.RIGHT.rotated(turn) * end_radius)
	for index in segments + 1:
		var turn := base + PI * 0.5 + PI * float(index) / segments
		points.append(from + Vector2.RIGHT.rotated(turn) * radius_from)
	return points


static func rounded_rect(rect: Rect2, radius: float, segments: int = 5) -> PackedVector2Array:
	var corner_radius := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var points := PackedVector2Array()
	var corners: Array[Vector2] = [
		rect.position + Vector2(rect.size.x - corner_radius, corner_radius),
		rect.position + Vector2(rect.size.x - corner_radius, rect.size.y - corner_radius),
		rect.position + Vector2(corner_radius, rect.size.y - corner_radius),
		rect.position + Vector2(corner_radius, corner_radius),
	]
	for corner in 4:
		for index in segments + 1:
			var angle := -PI * 0.5 + PI * 0.5 * corner + PI * 0.5 * float(index) / segments
			points.append(corners[corner] + Vector2(cos(angle), sin(angle)) * corner_radius)
	return points


## Geschlossener, weicher Umriss durch Kontrollpunkte (Catmull-Rom).
static func smooth(control: PackedVector2Array, subdivisions: int = 6) -> PackedVector2Array:
	var count := control.size()
	var points := PackedVector2Array()
	for index in count:
		var before := control[(index - 1 + count) % count]
		var start := control[index]
		var end := control[(index + 1) % count]
		var after := control[(index + 2) % count]
		for step in subdivisions:
			points.append(start.cubic_interpolate(end, before, after, float(step) / subdivisions))
	return points


## Spiegelt einen halben Umriss (rechte Seite, von oben nach unten) an der y-Achse.
static func mirrored(half: PackedVector2Array) -> PackedVector2Array:
	var points := half.duplicate()
	for index in range(half.size() - 1, -1, -1):
		if absf(half[index].x) > 0.01:
			points.append(Vector2(-half[index].x, half[index].y))
	return points


## Dieselben Punkte, an der y-Achse gespiegelt (für das zweite Teil eines Paars).
static func flipped(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for index in range(points.size() - 1, -1, -1):
		result.append(Vector2(-points[index].x, points[index].y))
	return result


static func star(
	center: Vector2, outer: float, inner: float, tips: int, turn: float = -PI * 0.5
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in tips * 2:
		var radius := outer if index % 2 == 0 else inner
		points.append(center + Vector2.RIGHT.rotated(turn + PI * float(index) / tips) * radius)
	return points


## Ringstück zwischen zwei Radien und zwei Winkeln.
static func arc_band(
	center: Vector2,
	inner: float,
	outer: float,
	from_angle: float,
	to_angle: float,
	segments: int = 16
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in segments + 1:
		var angle := lerpf(from_angle, to_angle, float(index) / segments)
		points.append(center + Vector2.RIGHT.rotated(angle) * outer)
	for index in segments + 1:
		var angle := lerpf(to_angle, from_angle, float(index) / segments)
		points.append(center + Vector2.RIGHT.rotated(angle) * inner)
	return points


## Offener Bogen als Linienzug (für Ketten und Schwingungslinien).
static func arc(
	center: Vector2,
	radius_x: float,
	radius_y: float,
	from_angle: float,
	to_angle: float,
	segments: int = 18
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in segments + 1:
		var angle := lerpf(from_angle, to_angle, float(index) / segments)
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points


static func moved(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	result.resize(points.size())
	for index in points.size():
		result[index] = points[index] + offset
	return result


static func area(points: PackedVector2Array) -> float:
	var sum := 0.0
	for index in points.size():
		var start := points[index]
		var end := points[(index + 1) % points.size()]
		sum += start.x * end.y - end.x * start.y
	return absf(sum) * 0.5
