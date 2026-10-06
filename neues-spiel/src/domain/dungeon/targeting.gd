class_name Targeting
extends RefCounted
## Zielwahl der Fähigkeiten (`targeting.ts` in TheIdle, PRD_Dungeon_Survival_Modus Abschnitt 5.4):
## der nächste Gegner zur Figur innerhalb der Reichweite und alle Gegner in einem Radius. Reine
## Funktionen ohne Szene und Zeit (Regel 5); die Kreis-Mathematik bleibt in der Domain (Regel 10).


## Der nächste Kandidat (Abstand der Mitten) innerhalb von `range_px` (der Rand zählt mit), oder
## `null`, wenn keiner in Reichweite ist (PRD: "kein Leerschuss"). Bei gleichem Abstand gewinnt der
## erste in der Liste.
static func find_nearest_target(
	origin: Vector2, candidates: Array[TargetCandidate], range_px: float
) -> TargetCandidate:
	var nearest: TargetCandidate = null
	var nearest_distance := INF

	for candidate in candidates:
		var distance := origin.distance_to(candidate.position)
		if distance > range_px:
			continue
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate
	return nearest


## Die IDs aller Kandidaten, die der Kreis um `center` trifft: Abstand der Mitten höchstens
## `radius_px` plus der eigene Radius des Kandidaten (der Rand zählt mit). In der Reihenfolge der
## Liste. Grundlage für Explosionsschaden, Feuerwelle, Flammenmantel und Meteorschauer.
static func find_enemies_in_radius(
	center: Vector2, candidates: Array[TargetCandidate], radius_px: float
) -> Array[String]:
	var found_ids: Array[String] = []
	for candidate in candidates:
		if center.distance_to(candidate.position) <= radius_px + candidate.radius:
			found_ids.append(candidate.id)
	return found_ids
