class_name EllipseShape
extends RefCounted
## Eine Ellipse mit waagerechter und senkrechter Halbachse (`EllipseShape` in warlockHitbox.ts in
## TheIdle) für die Hitbox einer Feuersäule. Nur Daten, nach `create` nie verändert; Treffer
## entscheidet `WarlockHitbox` (Regel 10).

## Mittelpunkt in Arena-Einheiten.
var center: Vector2
## Halbachse in x-Richtung.
var radius_x: float
## Halbachse in y-Richtung.
var radius_y: float


static func create(
	ellipse_center: Vector2, horizontal_radius: float, vertical_radius: float
) -> EllipseShape:
	assert(horizontal_radius > 0.0, "Die waagerechte Halbachse ist positiv: %f" % horizontal_radius)
	assert(vertical_radius > 0.0, "Die senkrechte Halbachse ist positiv: %f" % vertical_radius)
	var shape := EllipseShape.new()
	shape.center = ellipse_center
	shape.radius_x = horizontal_radius
	shape.radius_y = vertical_radius
	return shape
