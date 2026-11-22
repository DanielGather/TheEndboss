class_name CrowdTargeting
extends RefCounted
## Wo die meisten Gegner zusammenstehen (PRD Fähigkeiten-Wandlung 4.1, der Weltenbrecher zielt
## dorthin): reine Kreis-Mathematik ohne Szene (Regel 10).

## Kein Gegner im Suchkreis.
const NO_POINT: Vector2 = Vector2.INF


## Die Stelle des Gegners im Suchkreis um `center`, in dessen `group_radius` die meisten Gegner
## stehen (er selbst zählt mit); bei Gleichstand der näher an `center`. `NO_POINT` ohne Gegner im
## Suchkreis.
static func find_densest_point(
	enemies: Array[TargetCandidate], center: Vector2, search_radius: float, group_radius: float
) -> Vector2:
	var best := NO_POINT
	var best_count := 0
	var best_distance := INF
	for candidate in enemies:
		var distance := candidate.position.distance_to(center)
		if distance > search_radius:
			continue
		var count := 0
		for other in enemies:
			if other.position.distance_to(candidate.position) <= group_radius:
				count += 1
		if count > best_count or (count == best_count and distance < best_distance):
			best = candidate.position
			best_count = count
			best_distance = distance
	return best
