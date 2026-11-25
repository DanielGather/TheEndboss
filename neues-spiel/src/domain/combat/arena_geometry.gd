class_name ArenaGeometry
extends RefCounted
## Reine Geometrie der Arena (arenaGeometry.ts in TheIdle), unabhängig von einem Boss oder einer
## Mechanik. Dazu zwei Funktionen, die in der Referenz verstreut sind: das Begrenzen der Figur auf
## die Arena (`BossGame.updatePlayerMovement`) und die Einpassung ins Fenster
## (`computeArenaViewport`, jetzt der Zoom einer `Camera2D`, Beschluss 12). Alle Koordinaten sind
## die logischen Einheiten der `ArenaConfig`.


## Der Bereich, in dem die Mitte einer Figur mit diesem Hitbox-Radius liegen darf: die Arena,
## an jeder Seite um den Radius verkleinert.
static func get_walkable_rect(radius: float, arena_size: Vector2) -> Rect2:
	return get_walkable_rect_in(radius, Rect2(Vector2.ZERO, arena_size))


## Wie `get_walkable_rect` für einen Bereich, der nicht im Ursprung beginnt.
static func get_walkable_rect_in(radius: float, play_rect: Rect2) -> Rect2:
	return play_rect.grow(-radius)


## Hält die Mitte einer Figur mit diesem Hitbox-Radius in der Arena (jede Achse für sich).
static func clamp_to_arena(position: Vector2, radius: float, arena_size: Vector2) -> Vector2:
	return clamp_to_rect(position, radius, Rect2(Vector2.ZERO, arena_size))


## Wie `clamp_to_arena` für einen Bereich, der nicht im Ursprung beginnt.
static func clamp_to_rect(position: Vector2, radius: float, play_rect: Rect2) -> Vector2:
	assert(
		radius * 2.0 <= minf(play_rect.size.x, play_rect.size.y),
		"Der Radius passt nicht in die Arena."
	)
	var walkable_rect := get_walkable_rect_in(radius, play_rect)
	return Vector2(
		clampf(position.x, walkable_rect.position.x, walkable_rect.end.x),
		clampf(position.y, walkable_rect.position.y, walkable_rect.end.y),
	)


## Der Zoom, bei dem die ganze Arena in eine Fläche dieser Größe passt (der kleinere der beiden
## Faktoren, damit nichts abgeschnitten wird). Ersatz für `computeArenaViewport`: Die Kamera
## sitzt in der Mitte der Arena, damit entfällt der Versatz. Eine leere Fläche gibt 1 (die
## Referenz rechnet `Math.min(...) || 1`; ein Zoom von 0 wäre eine unbrauchbare Kamera).
static func compute_fit_zoom(view_size: Vector2, arena_size: Vector2) -> float:
	var fit_zoom := minf(view_size.x / arena_size.x, view_size.y / arena_size.y)
	if is_nan(fit_zoom) or fit_zoom <= 0.0:
		return 1.0
	return fit_zoom
