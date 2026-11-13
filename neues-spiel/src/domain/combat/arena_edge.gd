class_name ArenaEdge
extends RefCounted
## Punkte am Rand der Arena (PRD Boss3_Seelenhirte, Abschnitte 3.3 und 3.6): Dort öffnen sich die
## Portale der Opferseele und erscheinen die Schildträger. Reine Mathematik, der Zufall kommt als
## Parameter (Regel 5).


## Ein Punkt am Rand (um `inset` nach innen versetzt), mindestens `min_distance` von `away_from`:
## zufällig gezogen, höchstens `attempts` Mal; passt keiner, die Ecke, die am weitesten von
## `away_from` entfernt ist.
static func pick_point(
	arena_size: Vector2,
	inset: float,
	away_from: Vector2,
	min_distance: float,
	attempts: int,
	rng: RandomNumberGenerator
) -> Vector2:
	var edge := Rect2(Vector2.ONE * inset, arena_size - Vector2.ONE * inset * 2.0)
	for attempt in attempts:
		var candidate := point_on_edge(edge, rng.randf())
		if candidate.distance_to(away_from) >= min_distance:
			return candidate
	var corners: Array[Vector2] = [
		edge.position,
		Vector2(edge.end.x, edge.position.y),
		Vector2(edge.position.x, edge.end.y),
		edge.end,
	]
	var farthest := corners[0]
	for corner in corners:
		if corner.distance_to(away_from) > farthest.distance_to(away_from):
			farthest = corner
	return farthest


## Der Punkt auf dem Umfang des Rechtecks beim Anteil `fraction` (0 bis 1), im Uhrzeigersinn ab
## der linken oberen Ecke.
static func point_on_edge(edge: Rect2, fraction: float) -> Vector2:
	var width := edge.size.x
	var height := edge.size.y
	var distance := fraction * 2.0 * (width + height)
	if distance <= width:
		return edge.position + Vector2(distance, 0.0)
	distance -= width
	if distance <= height:
		return Vector2(edge.end.x, edge.position.y + distance)
	distance -= height
	if distance <= width:
		return Vector2(edge.end.x - distance, edge.end.y)
	distance -= width
	return Vector2(edge.position.x, edge.end.y - distance)
