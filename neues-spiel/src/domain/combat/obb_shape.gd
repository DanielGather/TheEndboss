class_name ObbShape
extends RefCounted
## Ein gedrehtes Rechteck (`ObbShape` in warlockHitbox.ts in TheIdle, Object-Oriented Bounding Box)
## für die Welle des Warlock: Die lokale x-Achse ist die Dicke und liegt in Flugrichtung, die lokale
## y-Achse ist die Länge und steht quer dazu. Nur Daten, nach `create` nie verändert; Treffer
## entscheidet `WarlockHitbox` (Regel 10).

## Mittelpunkt in Arena-Einheiten.
var center: Vector2
## Drehung im Bogenmaß (positiv = im Uhrzeigersinn, die y-Achse der Arena zeigt nach unten).
var rotation_rad: float
## Halbe Ausdehnung entlang der lokalen x-Achse (Dicke).
var half_thickness_px: float
## Halbe Ausdehnung entlang der lokalen y-Achse (Länge).
var half_length_px: float


static func create(
	box_center: Vector2, box_rotation_rad: float, half_thickness: float, half_length: float
) -> ObbShape:
	assert(half_thickness >= 0.0, "Die halbe Dicke ist nicht negativ: %f" % half_thickness)
	assert(half_length >= 0.0, "Die halbe Länge ist nicht negativ: %f" % half_length)
	var shape := ObbShape.new()
	shape.center = box_center
	shape.rotation_rad = box_rotation_rad
	shape.half_thickness_px = half_thickness
	shape.half_length_px = half_length
	return shape
