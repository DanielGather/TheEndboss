class_name EmberBeamForms
extends RefCounted
## Kreis-Mathematik der Glutstrahl-Talente (PRD Talentbäume der Zauber 7.2): wen eine Linie, ein
## Umkreis oder (ab Rang 4) ein Kegel oder ein kreisender Strahl berührt. Rein, ohne Zustand.


## Die Gegner, deren Kreis die Linie von `from` nach `to` mit der Breite `width_px` berührt (ohne
## `except_id`), nach Abstand zu `from`, höchstens `max_count` (Streifglut).
static func find_on_line(
	from: Vector2,
	to: Vector2,
	enemies: Array[TargetCandidate],
	width_px: float,
	except_id: String,
	max_count: int
) -> Array[TargetCandidate]:
	var touched: Array[TargetCandidate] = []
	for enemy in enemies:
		if enemy.id == except_id:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(enemy.position, from, to)
		if enemy.position.distance_to(closest) <= width_px / 2.0 + enemy.radius:
			touched.append(enemy)
	return _nearest_first(touched, from, max_count)


## Die Gegner, deren Kreis den Umkreis `radius_px` um `center` berührt (Glutausbruch).
static func find_in_radius(
	center: Vector2, enemies: Array[TargetCandidate], radius_px: float
) -> Array[TargetCandidate]:
	var inside: Array[TargetCandidate] = []
	for enemy in enemies:
		if center.distance_to(enemy.position) <= radius_px + enemy.radius:
			inside.append(enemy)
	return inside


## Die ersten `max_count` nach Abstand zu `from`.
static func _nearest_first(
	enemies: Array[TargetCandidate], from: Vector2, max_count: int
) -> Array[TargetCandidate]:
	enemies.sort_custom(
		func(a: TargetCandidate, b: TargetCandidate) -> bool:
			return a.position.distance_squared_to(from) < b.position.distance_squared_to(from)
	)
	return enemies.slice(0, maxi(0, max_count))
