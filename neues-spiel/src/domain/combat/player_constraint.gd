class_name PlayerConstraint
extends RefCounted
## Ein Kreis, in dem die Spielfigur bleiben muss (PRD Seelenhirte, Abschnitt 6: das
## Knochengefängnis). Die Figur läuft darin frei, aber nicht hinaus: Ihre ganze Hitbox bleibt im
## Kreis. Blink ist nicht eingeschränkt; wer draußen ist, wird nicht zurückgeholt (das entscheidet
## die Arena mit `contains` vor dem Schritt). Reine Kreis-Mathematik (Regel 10). Nach `create` nie
## verändert.

## Die Mitte des Kreises (Arena-Einheiten).
var center: Vector2
var radius: float


static func create(constraint_center: Vector2, constraint_radius: float) -> PlayerConstraint:
	assert(constraint_radius >= 0.0, "Ein Kreis hat keinen negativen Radius.")
	var constraint := PlayerConstraint.new()
	constraint.center = constraint_center
	constraint.radius = constraint_radius
	return constraint


## Liegt dieser Punkt (die Mitte der Figur) im Kreis? Genau auf dem Rand zählt als innen.
func contains(point: Vector2) -> bool:
	return center.distance_to(point) <= radius


## Der Punkt, in den Kreis geholt: unverändert, wenn er darin liegt, sonst in seiner Richtung auf
## den Rand. So startet ein Feuerball der gefangenen Figur im Käfig, auch wenn die Stabspitze
## hinausragt.
func clamp_point(point: Vector2) -> Vector2:
	var offset := point - center
	if offset.length() <= radius:
		return point
	return center + offset.normalized() * radius


## Die Mitte, auf die der Körper muss, damit er ganz im Kreis liegt: unverändert, wenn er schon
## passt, sonst in seiner Richtung zurück an den Rand. Ist der Körper größer als der Kreis, die
## Mitte des Kreises.
func clamp_center(body: CircleHitbox) -> Vector2:
	var max_distance := maxf(0.0, radius - body.radius)
	var offset := body.center - center
	if offset.length() <= max_distance:
		return body.center
	return center + offset.normalized() * max_distance
