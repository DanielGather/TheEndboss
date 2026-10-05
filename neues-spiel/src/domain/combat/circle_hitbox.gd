class_name CircleHitbox
extends RefCounted
## Ein Kollisionskreis (`{ x, y, radius }` in TheIdle): nur Daten. Treffer entscheidet die Domain
## (Kreis-Mathematik), nicht die Szene und nicht die Godot-Physik (Regel 10). Mittelpunkt und
## Radius in Arena-Einheiten.

var center: Vector2
var radius: float


static func create(circle_center: Vector2, circle_radius: float) -> CircleHitbox:
	assert(circle_radius >= 0.0, "Ein Kreis hat keinen negativen Radius.")
	var hitbox := CircleHitbox.new()
	hitbox.center = circle_center
	hitbox.radius = circle_radius
	return hitbox
