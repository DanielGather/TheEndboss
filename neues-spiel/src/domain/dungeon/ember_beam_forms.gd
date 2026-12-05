class_name EmberBeamForms
extends RefCounted
## Kreis-Mathematik der Glutstrahl-Talente (PRD Talentbäume der Zauber 7.2): wen eine Linie, ein
## Umkreis, ein Kegel (Schweißbrenner) oder ein kreisender Strahl (Leuchtfeuer) berührt. Rein, ohne
## Zustand.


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


## Schweißbrenner: die Gegner, deren Kreis den Kegel mit der ganzen Öffnung `cone_deg` von `origin`
## zum Ziel berührt (in Reichweite, ohne das Ziel), nach Abstand, höchstens `max_count`.
static func find_in_cone(
	origin: Vector2,
	target: TargetCandidate,
	enemies: Array[TargetCandidate],
	range_px: float,
	cone_deg: float,
	max_count: int
) -> Array[TargetCandidate]:
	var toward := target.position - origin
	var direction := Vector2.RIGHT if toward.is_zero_approx() else toward.normalized()
	var half_cone := deg_to_rad(cone_deg) / 2.0
	var inside: Array[TargetCandidate] = []
	for enemy in enemies:
		if enemy.id == target.id:
			continue
		var offset := enemy.position - origin
		var distance := offset.length()
		if distance > range_px + enemy.radius:
			continue
		if (
			distance <= enemy.radius
			or absf(direction.angle_to(offset)) <= half_cone + _half_width(enemy, distance)
		):
			inside.append(enemy)
	return _nearest_first(inside, origin, max_count)


## Leuchtfeuer: Überstreicht ein Strahl, der von `start_angle` um `turn` (Bogenmaß) weiterdreht,
## den Kreis des Gegners (in Reichweite)?
static func is_swept(
	origin: Vector2, enemy: TargetCandidate, range_px: float, start_angle: float, turn: float
) -> bool:
	var offset := enemy.position - origin
	var distance := offset.length()
	if distance > range_px + enemy.radius:
		return false
	if distance <= enemy.radius:
		return true
	var half_width := _half_width(enemy, distance)
	var relative := fposmod(offset.angle() - start_angle, TAU)
	return relative <= turn + half_width or relative >= TAU - half_width


## Der halbe Winkel, unter dem der Kreis des Gegners aus diesem Abstand erscheint.
static func _half_width(enemy: TargetCandidate, distance: float) -> float:
	return asin(minf(1.0, enemy.radius / distance))


## Die ersten `max_count` nach Abstand zu `from`.
static func _nearest_first(
	enemies: Array[TargetCandidate], from: Vector2, max_count: int
) -> Array[TargetCandidate]:
	enemies.sort_custom(
		func(a: TargetCandidate, b: TargetCandidate) -> bool:
			return a.position.distance_squared_to(from) < b.position.distance_squared_to(from)
	)
	return enemies.slice(0, maxi(0, max_count))
