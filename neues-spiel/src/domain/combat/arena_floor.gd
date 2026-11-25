class_name ArenaFloor
extends RefCounted
## Der begehbare Boden einer Arena aus Kacheln (PRD Boss4_Archivar, Abschnitt 6.2): Boden, Abgrund
## und Wände. Die Figur gleitet an allem entlang, was kein Boden ist. Außerhalb des Rasters ist
## alles Boden, dort begrenzt der Bereich der Arena (`BossCharacter.get_play_rect`). Reine
## Kreis-Mathematik (Regel 10).

## Was eine Zelle ist. Durch eine `BLINK_WALL` und über `VOID` kann man blinken.
enum CellKind { FLOOR, VOID, WALL, BLINK_WALL }

## Schrittweite, in der ein Blink geprüft wird (Einheiten).
const BLINK_STEP: float = 8.0
## Toleranz beim Berühren einer Zelle (Einheiten).
const CONTACT_EPSILON: float = 0.01

## Ecke links oben in Arena-Einheiten.
var origin: Vector2
## Breite und Höhe in Zellen.
var size: Vector2i
## Kantenlänge einer Zelle.
var cell_size: float

var _cells: Array[CellKind] = []


## Ein Raster aus lauter Boden.
static func create(
	floor_origin: Vector2, floor_size: Vector2i, floor_cell_size: float
) -> ArenaFloor:
	assert(floor_size.x > 0 and floor_size.y > 0, "Ein Boden hat mindestens eine Zelle.")
	assert(floor_cell_size > 0.0, "Eine Zelle ist größer als 0.")
	var arena_floor := ArenaFloor.new()
	arena_floor.origin = floor_origin
	arena_floor.size = floor_size
	arena_floor.cell_size = floor_cell_size
	arena_floor._cells.resize(floor_size.x * floor_size.y)
	arena_floor.fill(CellKind.FLOOR)
	return arena_floor


## Macht alle Zellen zu dieser Art.
func fill(kind: CellKind) -> void:
	_cells.fill(kind)


func set_cell(cell: Vector2i, kind: CellKind) -> void:
	if is_inside(cell):
		_cells[cell.y * size.x + cell.x] = kind


## Die Art dieser Zelle; außerhalb des Rasters Boden.
func get_cell(cell: Vector2i) -> CellKind:
	return _cells[cell.y * size.x + cell.x] if is_inside(cell) else CellKind.FLOOR


func is_inside(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


## Die Zelle, in der dieser Punkt liegt (auch außerhalb des Rasters).
func get_cell_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - origin) / cell_size).floor())


## Die Mitte dieser Zelle.
func get_center(cell: Vector2i) -> Vector2:
	return origin + (Vector2(cell) + Vector2.ONE / 2.0) * cell_size


## Liegt unter diesem Punkt Boden?
func is_walkable_at(point: Vector2) -> bool:
	return get_cell(get_cell_at(point)) == CellKind.FLOOR


## Wo ein Kreis landet, der von `from` nach `to_center` geht: erst x, dann y; an gesperrten Zellen
## bleibt er in dieser Richtung stehen. Ragt er schon in eine Zelle (sie brach gerade weg), kommt
## er heraus, aber nicht tiefer hinein.
func resolve_move(from: CircleHitbox, to_center: Vector2) -> Vector2:
	var moved := from.center
	moved.x = _resolve_axis(moved, from.radius, to_center.x, Vector2.AXIS_X)
	moved.y = _resolve_axis(moved, from.radius, to_center.y, Vector2.AXIS_Y)
	return moved


## Wo ein Blink landet: Eine `WALL` beendet ihn davor, `BLINK_WALL` und `VOID` nicht. Läge das Ende
## in einer `BLINK_WALL`, landet er davor.
func resolve_blink(from: Vector2, target: Vector2, radius: float) -> Vector2:
	var landing := from
	var steps := ceili(from.distance_to(target) / BLINK_STEP)
	for step in range(1, steps + 1):
		var point := from.move_toward(target, step * BLINK_STEP)
		if _touches(point, radius, CellKind.WALL):
			return landing
		if not _touches(point, radius, CellKind.BLINK_WALL):
			landing = point
	return landing


## Die Mitte der nächsten Boden-Zelle (Rettung nach einem Sturz); ohne Boden der Punkt selbst.
func nearest_floor_center(point: Vector2) -> Vector2:
	var nearest := point
	var nearest_distance := INF
	for index in _cells.size():
		if _cells[index] != CellKind.FLOOR:
			continue
		var center := get_center(Vector2i(index % size.x, floori(float(index) / size.x)))
		var distance := center.distance_squared_to(point)
		if distance < nearest_distance:
			nearest = center
			nearest_distance = distance
	return nearest


## Wie weit der Kreis auf dieser Achse kommt: Jede gesperrte Zelle sperrt einen Abschnitt, der so
## breit ist, wie der Kreis in seiner Lage quer dazu an sie heranreicht.
func _resolve_axis(from: Vector2, radius: float, target: float, axis: Vector2.Axis) -> float:
	var across := Vector2.AXIS_Y if axis == Vector2.AXIS_X else Vector2.AXIS_X
	var start := from[axis]
	var resolved := target
	var to := from
	to[axis] = target
	for cell in _get_cells_between(from, to, radius):
		if get_cell(cell) == CellKind.FLOOR:
			continue
		var center := get_center(cell)
		var gap := absf(from[across] - center[across]) - cell_size / 2.0
		if gap >= radius - CONTACT_EPSILON:
			continue
		var reach := cell_size / 2.0 + sqrt(radius * radius - maxf(gap, 0.0) ** 2)
		if target > start and start < center[axis]:
			resolved = minf(resolved, maxf(start, center[axis] - reach))
		elif target < start and start > center[axis]:
			resolved = maxf(resolved, minf(start, center[axis] + reach))
	return resolved


func _touches(point: Vector2, radius: float, kind: CellKind) -> bool:
	for cell in _get_cells_between(point, point, radius):
		if get_cell(cell) != kind:
			continue
		var rect := Rect2(origin + Vector2(cell) * cell_size, Vector2.ONE * cell_size)
		if point.distance_to(point.clamp(rect.position, rect.end)) < radius - CONTACT_EPSILON:
			return true
	return false


## Alle Zellen im Rechteck um den Weg von `from` nach `to`.
func _get_cells_between(from: Vector2, to: Vector2, radius: float) -> Array[Vector2i]:
	var first := get_cell_at(from.min(to) - Vector2.ONE * radius)
	var last := get_cell_at(from.max(to) + Vector2.ONE * radius)
	var cells: Array[Vector2i] = []
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			cells.append(Vector2i(x, y))
	return cells
