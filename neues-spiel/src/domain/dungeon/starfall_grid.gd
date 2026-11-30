class_name StarfallGrid
extends RefCounted
## Das Raster des Sternenregens (PRD Fähigkeiten-Wandlung 4.1): Meteore gleichmäßig über einen
## Bereich um die Figur, der in der Welt bleibt, und die Verzögerung jedes Meteors, damit sie als
## Welle von einer Seite zur anderen einschlagen. Reine Rechnung (Regel 5).

## Die Welle läuft von links nach rechts, rechts nach links, oben nach unten oder unten nach oben.
enum Sweep { LEFT_TO_RIGHT, RIGHT_TO_LEFT, TOP_TO_BOTTOM, BOTTOM_TO_TOP }

## Wie stark das Raster je Versuch gröber wird, wenn es zu viele Meteore wären (Rechendetail).
const COARSEN_STEP: float = 1.1


## Der bedeckte Bereich: `cover_size` um `center`, in die Welt geschoben (nie größer als sie). Die
## Welt reicht von `origin` bis `origin + world_size` (der Spielbereich, `PlayArea`).
static func build_area(
	center: Vector2, cover_size: Vector2, world_size: Vector2, origin: Vector2 = Vector2.ZERO
) -> Rect2:
	var size := Vector2(minf(cover_size.x, world_size.x), minf(cover_size.y, world_size.y))
	var corner := center - origin - size / 2.0
	corner.x = clampf(corner.x, 0.0, world_size.x - size.x)
	corner.y = clampf(corner.y, 0.0, world_size.y - size.y)
	return Rect2(origin + corner, size)


## Die Mitten der Meteore: ein gleichmäßiges Raster über `area` mit etwa `spacing` Abstand,
## höchstens `max_strikes` (sonst wird der Abstand größer).
static func build_points(area: Rect2, spacing: float, max_strikes: int) -> Array[Vector2]:
	var used_spacing := spacing
	var columns := maxi(1, ceili(area.size.x / used_spacing))
	var rows := maxi(1, ceili(area.size.y / used_spacing))
	while columns * rows > max_strikes:
		used_spacing *= COARSEN_STEP
		columns = maxi(1, ceili(area.size.x / used_spacing))
		rows = maxi(1, ceili(area.size.y / used_spacing))
	var points: Array[Vector2] = []
	for row in rows:
		for column in columns:
			points.append(
				(
					area.position
					+ Vector2(
						(column + 0.5) * area.size.x / columns, (row + 0.5) * area.size.y / rows
					)
				)
			)
	return points


## Wie viel später ein Meteor an `point` einschlägt als der erste: 0 auf der Startseite,
## `sweep_ms` auf der gegenüberliegenden.
static func get_delay_ms(point: Vector2, area: Rect2, sweep: Sweep, sweep_ms: float) -> float:
	var share := 0.0
	match sweep:
		Sweep.LEFT_TO_RIGHT:
			share = (point.x - area.position.x) / area.size.x
		Sweep.RIGHT_TO_LEFT:
			share = (area.end.x - point.x) / area.size.x
		Sweep.TOP_TO_BOTTOM:
			share = (point.y - area.position.y) / area.size.y
		Sweep.BOTTOM_TO_TOP:
			share = (area.end.y - point.y) / area.size.y
	return clampf(share, 0.0, 1.0) * sweep_ms
