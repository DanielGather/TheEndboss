class_name ItemArtPainter
extends RefCounted
## Zeichenhilfe für die Item-Bilder (Vorbild: CFBTS `Painter`). Zeichnet Vektorformen im
## Hausstil: dunkler Umriss, flache Füllung, eine Schattenseite und ein heller Rand.
## Alle Koordinaten sind logische Einheiten (64 je Rasterzelle); die Grundtransformation des
## Back-Skripts skaliert sie auf die Bildgröße.

const OUTLINE: Color = Color(0.05, 0.045, 0.08)
const MIN_AREA: float = 0.2
const DEFAULT_OUTLINE_WIDTH: float = 1.7

var canvas: CanvasItem = null
## Richtung zum Licht, überwiegend von oben, damit auch gespiegelte Bilder stimmen.
var light: Vector2 = Vector2(-0.38, -0.92).normalized()
var outline_width: float = DEFAULT_OUTLINE_WIDTH
## So viele Formen hat `fill()` ausgelassen, weil sie sich nicht in Dreiecke zerlegen ließen
## (meist ein Umriss, der sich selbst schneidet). Das Back-Skript meldet das als Fehler.
var skipped_shape_count: int = 0

var _stack: Array[Transform2D] = []
var _width_stack: Array[float] = []
var _current: Transform2D = Transform2D.IDENTITY


func begin(target: CanvasItem, base: Transform2D) -> void:
	canvas = target
	_current = base
	_stack.clear()
	_width_stack.clear()
	outline_width = DEFAULT_OUTLINE_WIDTH
	skipped_shape_count = 0
	canvas.draw_set_transform_matrix(_current)


## Wendet eine lokale Transformation auf alles Folgende an, bis `pop()`. Der Umriss bleibt dabei
## gleich breit: Eine vergrößerte Zeichnung bekommt keinen dickeren Rand.
func push(local: Transform2D) -> void:
	_stack.append(_current)
	_width_stack.append(outline_width)
	_current = _current * local
	outline_width /= maxf(0.01, local.get_scale().x)
	canvas.draw_set_transform_matrix(_current)


func pop() -> void:
	_current = _stack.pop_back()
	outline_width = _width_stack.pop_back()
	canvas.draw_set_transform_matrix(_current)


## Verschiebt alles Folgende, bis `pop()`.
func push_offset(offset: Vector2) -> void:
	push(Transform2D(0.0, offset))


## Einfache Füllung. Entartete Formen werden ausgelassen und gezählt statt einen Fehler zu werfen.
func fill(points: PackedVector2Array, color: Color) -> void:
	if points.size() < 3 or ItemArtShapes.area(points) < MIN_AREA:
		return
	if Geometry2D.triangulate_polygon(points).is_empty():
		skipped_shape_count += 1
		return
	canvas.draw_colored_polygon(points, color)


func fill_many(polygons: Array[PackedVector2Array], color: Color) -> void:
	for polygon in polygons:
		if not Geometry2D.is_polygon_clockwise(polygon):
			fill(polygon, color)


## Weiches Leuchten: in der Mitte die Farbe, am Rand durchsichtig.
func glow(center: Vector2, radius: float, color: Color, segments: int = 28) -> void:
	var edge := Color(color, 0.0)
	for index in segments:
		var start := center + Vector2.RIGHT.rotated(TAU * float(index) / segments) * radius
		var end := center + Vector2.RIGHT.rotated(TAU * float(index + 1) / segments) * radius
		canvas.draw_polygon(
			PackedVector2Array([center, start, end]), PackedColorArray([color, edge, edge])
		)


func outline(points: PackedVector2Array, width: float = -1.0, color: Color = OUTLINE) -> void:
	var grow := outline_width if width < 0.0 else width
	if grow <= 0.0:
		return
	fill_many(Geometry2D.offset_polygon(points, grow, Geometry2D.JOIN_ROUND), color)


## Der Hausstil in einem Aufruf: Umriss, Füllung, Schattenseite und heller Rand.
## `depth` ist, wie weit Schatten und Rand in die Form reichen (logische Einheiten).
func shape(
	points: PackedVector2Array, color: Color, depth: float = 3.0, with_outline: bool = true
) -> void:
	if points.size() < 3:
		return
	if with_outline:
		outline(points)
	fill(points, color)
	if depth <= 0.0:
		return
	var shadow_side := ItemArtShapes.moved(points, light * depth)
	fill_many(Geometry2D.clip_polygons(points, shadow_side), shade_color(color))
	var lit_side := ItemArtShapes.moved(points, -light * depth * 0.45)
	fill_many(Geometry2D.clip_polygons(points, lit_side), rim_color(color))


## Schattenton: dunkler und zu kaltem Violett verschoben.
static func shade_color(color: Color) -> Color:
	var shaded := color.darkened(0.34)
	return Color(shaded.r * 0.92, shaded.g * 0.9, minf(1.0, shaded.b * 1.08 + 0.02), color.a)


## Randlicht: heller und leicht warm.
static func rim_color(color: Color) -> Color:
	var lit := color.lightened(0.32)
	return Color(minf(1.0, lit.r + 0.04), minf(1.0, lit.g + 0.02), lit.b, color.a)


func line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	fill(ItemArtShapes.capsule(from, to, width * 0.5, width * 0.5, 5), color)


## Dicke Linie mit Umriss, z. B. für Schäfte, Riemen und Knochen.
func bar(from: Vector2, to: Vector2, color: Color, width: float, depth: float = 1.2) -> void:
	shape(ItemArtShapes.capsule(from, to, width * 0.5, width * 0.5, 5), color, depth)


func polyline(points: PackedVector2Array, color: Color, width: float) -> void:
	for index in points.size() - 1:
		line(points[index], points[index + 1], color, width)


## Linienzug mit dunklem Rand darunter (Ketten, Nähte auf hellem Grund).
func edged_polyline(points: PackedVector2Array, color: Color, width: float) -> void:
	polyline(points, OUTLINE, width + outline_width * 2.0)
	polyline(points, color, width)


func dot(center: Vector2, radius: float, color: Color) -> void:
	fill(ItemArtShapes.circle(center, radius, 14), color)
