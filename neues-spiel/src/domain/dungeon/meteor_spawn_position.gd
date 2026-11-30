class_name MeteorSpawnPosition
extends RefCounted
## Die Platzierung neu fallender Meteore (`findValidMeteorSpawnPosition` in meteorSpawnPosition.ts
## in TheIdle), eine reine Entscheidung (Regel 5). Sie löst zwei Punkte aus dem Feedback zur
## Referenz: (a) Ein Meteor ragt nie mit seinem vollen sichtbaren Radius über den Kartenrand hinaus,
## egal wie groß der Spawn-Radius ist (ein naiver Rand-Clamp je Achse würde viele Meteore auf
## dieselbe Kante oder Ecke projizieren und Klumpen erzeugen). (b) Zwei Meteor-Kreise (bestehende
## oder im selben Schwung schon platzierte) überlappen sich höchstens um `max_overlap_fraction` der
## Summe ihrer Radien.
##
## Beides per Rejection-Sampling: mehrere zufällige Kandidaten probieren, den ersten nehmen, der
## beides erfüllt. Nach `MAX_PLACEMENT_ATTEMPTS` erfolglosen Versuchen lieber ein Meteor, der
## (selten) etwas zu nah an einem anderen liegt, als einer, der fehlt oder eine Endlosschleife
## auslöst.
##
## **Würfe:** Die Referenz würfelt träge mit `random()` und hört beim ersten Treffer auf. Hier
## würfelt `find_valid` mit dem übergebenen `RandomNumberGenerator` immer alle Versuche (zwei
## Würfe je Versuch, 40 insgesamt), damit ein Aufruf immer gleich viel verbraucht und der Kern
## (`place_from_rolls`) rein bleibt: Er bekommt die Würfe als Liste und ist mit festen Zahlen
## testbar (ein Generator lässt sich nicht auf genau 0 oder 1 setzen). Die Verteilung ist dieselbe,
## weil die Versuche unabhängig sind.

## Reiner Algorithmus-Wert (Versuchsbudget), kein Spielwert: Mehr kostet nur ein paar Rechenschritte
## im seltenen Fall vieler Meteore.
const MAX_PLACEMENT_ATTEMPTS: int = 20


## Eine Platzierung mit Würfen aus `rng`. Die Welt reicht von `origin` bis `origin + world_size`
## (der Spielbereich, `PlayArea`).
## `existing_meteors` sind bestehende und schon platzierte Meteore (Mitte und Radius).
static func find_valid(
	player_position: Vector2,
	spawn_radius_px: float,
	meteor_radius_px: float,
	world_size: Vector2,
	existing_meteors: Array[CircleHitbox],
	max_overlap_fraction: float,
	rng: RandomNumberGenerator,
	origin: Vector2 = Vector2.ZERO
) -> Vector2:
	var rolls: Array[Vector2] = []
	for attempt in MAX_PLACEMENT_ATTEMPTS:
		var angle_roll := rng.randf()
		var distance_roll := rng.randf()
		rolls.append(Vector2(angle_roll, distance_roll))
	return place_from_rolls(
		rolls,
		player_position,
		spawn_radius_px,
		meteor_radius_px,
		world_size,
		existing_meteors,
		max_overlap_fraction,
		origin
	)


## Der Kern: Jeder Eintrag von `rolls` ist ein Versuch (x = Wurf für den Winkel, y = Wurf für den
## Abstand, beide 0 bis 1); es zählen höchstens `MAX_PLACEMENT_ATTEMPTS`. Ein Kandidat liegt im
## Kreis um die Figur (Winkel = Wurf mal 2 Pi, Abstand = Wurf mal Spawn-Radius). Liegt der Kreis des
## Meteors nicht ganz in der Welt, ist der Versuch verloren. Den ersten Kandidaten im Bild merkt
## sich die Funktion als Rückfall; der erste, der außerdem nicht zu stark überlappt, gewinnt. Gibt
## es keinen, gilt der Rückfall, und fehlt auch der, die auf den Rand der Welt begrenzte Figur.
static func place_from_rolls(
	rolls: Array[Vector2],
	player_position: Vector2,
	spawn_radius_px: float,
	meteor_radius_px: float,
	world_size: Vector2,
	existing_meteors: Array[CircleHitbox],
	max_overlap_fraction: float,
	origin: Vector2 = Vector2.ZERO
) -> Vector2:
	var min_corner := Vector2(meteor_radius_px, meteor_radius_px)
	var max_corner := Vector2(
		maxf(min_corner.x, world_size.x - meteor_radius_px),
		maxf(min_corner.y, world_size.y - meteor_radius_px)
	)
	min_corner += origin
	max_corner += origin

	var on_screen_fallback: Variant = null
	for attempt in mini(rolls.size(), MAX_PLACEMENT_ATTEMPTS):
		var angle := rolls[attempt].x * TAU
		var distance := rolls[attempt].y * spawn_radius_px
		var candidate := player_position + Vector2(cos(angle), sin(angle)) * distance
		if not _is_inside(candidate, min_corner, max_corner):
			continue
		if on_screen_fallback == null:
			on_screen_fallback = candidate
		if not _overlaps_too_much(
			candidate, meteor_radius_px, existing_meteors, max_overlap_fraction
		):
			return candidate

	if on_screen_fallback != null:
		return on_screen_fallback
	return player_position.clamp(min_corner, max_corner)


static func _is_inside(point: Vector2, min_corner: Vector2, max_corner: Vector2) -> bool:
	return (
		point.x >= min_corner.x
		and point.x <= max_corner.x
		and point.y >= min_corner.y
		and point.y <= max_corner.y
	)


## Liegt der Kandidat näher an einem Meteor, als der Abstand der Radien abzüglich der erlaubten
## Überlappung zulässt? Genau auf dem nötigen Abstand ist er erlaubt.
static func _overlaps_too_much(
	candidate: Vector2,
	meteor_radius_px: float,
	existing_meteors: Array[CircleHitbox],
	max_overlap_fraction: float
) -> bool:
	for other in existing_meteors:
		var required_distance := (meteor_radius_px + other.radius) * (1.0 - max_overlap_fraction)
		if candidate.distance_to(other.center) < required_distance:
			return true
	return false
